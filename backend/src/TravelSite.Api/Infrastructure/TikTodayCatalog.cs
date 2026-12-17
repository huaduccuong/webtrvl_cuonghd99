using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Text.Json;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.AspNetCore.WebUtilities;
using Product = TravelSite.Api.Controllers.Admin.TikTokProductsController.Product;

namespace TravelSite.Api.Infrastructure;

public sealed class TikTodayCatalog(HttpClient client, IConfiguration configuration, IMemoryCache cache)
{
    private const string Ranking = "bestsellers";
    private static readonly SemaphoreSlim RequestGate = new(1);
    private static readonly Dictionary<string, string> InsightsCategories = new(StringComparer.OrdinalIgnoreCase)
    {
        ["Home Supplies"] = "600001", ["Kitchenware"] = "600024", ["Household Appliances"] = "600942",
        ["Womenswear & Underwear"] = "601152", ["Muslim Fashion"] = "601303", ["Shoes"] = "601352",
        ["Beauty & Personal Care"] = "601450", ["Phones & Electronics"] = "601739",
        ["Computers & Office Equipment"] = "601755", ["Pet Supplies"] = "602118", ["Baby & Maternity"] = "602284",
        ["Sports & Outdoor"] = "603014", ["Sports & Outdoors"] = "603014", ["Toys & Hobbies"] = "604206",
        ["Furniture"] = "604453", ["Tools & Hardware"] = "604579", ["Home Improvement"] = "604968",
        ["Automotive & Motorcycle"] = "605196", ["Fashion Accessories"] = "605248",
        ["Food & Beverages"] = "700437", ["Health"] = "700645", ["Books, Magazines & Audio"] = "801928",
        ["Kids' Fashion"] = "802184", ["Menswear & Underwear"] = "824328", ["Luggage & Bags"] = "824584",
        ["Virtual Products"] = "834312", ["Pre-Owned"] = "856720", ["Collectibles"] = "951432",
        ["Jewelry Accessories & Derivatives"] = "953224"
    };
    private static DateTimeOffset nextRequest;
    private string ApiKey => configuration["TikTokCatalog:TikTodayApiKey"]?.Trim() ?? "";
    public bool IsConfigured => ApiKey.Length > 0;

    public async Task<OfferSuggestion> OfferAsync(string id, CancellationToken ct)
    {
        var details = await FetchAsync($"products/{id}/details", TimeSpan.FromHours(1), ct);
        var title = Str(details, "title");
        if (Str(details, "product_id") != id || string.IsNullOrWhiteSpace(title))
            throw new JsonException("Invalid TikToday product details.");
        var price = Read(details, "price");
        var salePrice = Str(price, "sale_price_text");
        if (string.IsNullOrWhiteSpace(salePrice) && Str(price, "currency") == "VND" && Amount(price, "sale_price") is { } amount)
            salePrice = amount.ToString("N0", CultureInfo.GetCultureInfo("vi-VN")) + " ₫";
        return new OfferSuggestion(title, salePrice, Str(price, "discount"));
    }

    public sealed record OfferSuggestion(string ProductTitle, string? SalePrice, string? Discount);

    private const string QuotaCacheKey = "TikToday.ProductQuota";

    public async Task<QuotaStatus?> QuotaAsync(CancellationToken ct)
    {
        if (!IsConfigured) return null;
        var current = cache.Get<QuotaStatus>(QuotaCacheKey);
        if (current is not null && DateTimeOffset.UtcNow - current.CheckedAt < TimeSpan.FromSeconds(30)
            && (current.ResetAt is null || current.ResetAt > DateTimeOffset.UtcNow))
            return current;

        await FetchAsync("/health/v1/check", TimeSpan.FromSeconds(30), ct);
        current = cache.Get<QuotaStatus>(QuotaCacheKey);
        return current?.ResetAt <= DateTimeOffset.UtcNow ? null : current;
    }

    private void RememberQuota(HttpResponseMessage response)
    {
        if (!response.Headers.TryGetValues("X-Quota-Remaining", out var remainingHeader)
            || !int.TryParse(remainingHeader.FirstOrDefault(), NumberStyles.None, CultureInfo.InvariantCulture, out var remaining))
            return;

        var now = DateTimeOffset.UtcNow;
        DateTimeOffset? resetAt = response.Headers.TryGetValues("X-Quota-Reset", out var resetHeader)
            && int.TryParse(resetHeader.FirstOrDefault(), NumberStyles.None, CultureInfo.InvariantCulture, out var seconds)
            ? now.AddSeconds(seconds) : null;
        cache.Set(QuotaCacheKey, new QuotaStatus(remaining, now, resetAt), TimeSpan.FromDays(1));
    }

    public async Task<ProductSnapshot> SnapshotAsync(string id, CancellationToken ct)
    {
        var details = await FetchAsync($"products/{id}/details", TimeSpan.FromHours(1), ct);
        if (Str(details, "product_id") != id) throw new JsonException("Invalid TikToday product ID.");
        JsonElement? insights = null;
        try
        {
            insights = await FetchAsync($"products/{id}/insights", TimeSpan.FromHours(1), ct);
        }
        catch (HttpRequestException error) when (error.StatusCode is HttpStatusCode.Forbidden or HttpStatusCode.NotFound
            or HttpStatusCode.TooManyRequests or >= HttpStatusCode.InternalServerError) { }
        catch (OperationCanceledException) when (!ct.IsCancellationRequested) { }
        return new ProductSnapshot(details, insights, DateTimeOffset.UtcNow);
    }

    public async Task<Product> CaptureAsync(Product product, string id, CancellationToken ct)
    {
        var snapshot = await SnapshotAsync(id, ct);
        var details = snapshot.Details;
        var insights = snapshot.Insights.GetValueOrDefault();
        return product with
        {
            Snapshot = snapshot,
            Rating = product.Rating ?? Amount(details, "rating"),
            ReviewCount = product.ReviewCount ?? Count(details, "review_count"),
            Sold = product.Sold ?? Amount(details, "sold_count"),
            MonthlySales = product.Sold.HasValue && product.MonthlySales == true,
            CommissionRate = product.CommissionRate ?? Amount(insights, "commission_rate"),
            EstimatedRevenue = product.EstimatedRevenue ?? Amount(insights, "revenue")
        };
    }

    public async Task<SearchResult> InsightsAsync(string? keyword, string? category, int offset, CancellationToken ct)
    {
        category = await InsightsCategoryAsync(category, ct);
        var query = new Dictionary<string, string?> {
            ["keyword"] = keyword, ["category_id"] = category, ["sort"] = "revenue",
            ["offset"] = offset.ToString(CultureInfo.InvariantCulture), ["limit"] = "10"
        };
        var data = await FetchAsync(QueryHelpers.AddQueryString("products/insights", query), TimeSpan.FromMinutes(15), ct);
        var items = Read(data, "items");
        var products = Products(items, null, false).ToArray();
        var next = offset + items.GetArrayLength();
        return new SearchResult(products, next > offset && next <= 990 && next < Count(data, "total")
            ? next.ToString(CultureInfo.InvariantCulture) : null, false);
    }

    private async Task<string?> InsightsCategoryAsync(string? category, CancellationToken ct)
    {
        if (category is null || InsightsCategories.ContainsValue(category)) return category;
        var categories = await CategoriesAsync(ct);
        var selected = categories.FirstOrDefault(item => item.Id == category);
        var root = selected?.ParentId is { } parent ? categories.FirstOrDefault(item => item.Id == parent) : selected;
        if (root?.Name.Equals("All", StringComparison.OrdinalIgnoreCase) == true) return null;
        if (root is not null && InsightsCategories.TryGetValue(root.Name, out var mapped)) return mapped;
        throw new HttpRequestException("No corresponding TikToday insights category.", null, HttpStatusCode.NotFound);
    }

    public async Task<Video[]> VideosAsync(string? keyword, string? handle, CancellationToken ct)
    {
        var data = handle is null
            ? await FetchAsync("/video/v1/videos/search", TimeSpan.FromMinutes(15), ct,
                JsonSerializer.Serialize(new { query = keyword, limit = 12 }))
            : await FetchAsync($"/creator/v1/creators/{handle}/videos?limit=12", TimeSpan.FromMinutes(15), ct);
        return Items(data).Select(item =>
        {
            var author = Read(item, "author");
            var stats = Read(item, "stats");
            return new Video(Str(item, "id"), Str(item, "description"),
                handle ?? Str(author, "handle") ?? Str(author, "unique_id") ?? Str(author, "uniqueId") ?? Str(author, "username"),
                Amount(item, "create_time"), Amount(stats, "play_count") ?? Amount(stats, "playCount") ?? Amount(stats, "view_count"),
                Amount(stats, "digg_count") ?? Amount(stats, "diggCount") ?? Amount(stats, "like_count"),
                Read(item, "is_ad").ValueKind == JsonValueKind.True);
        }).Where(item => IsProductId(item.Id)).DistinctBy(item => item.Id).ToArray();
    }

    public async Task<Creator[]> CreatorsAsync(string? keyword, string? category, CancellationToken ct)
    {
        var data = category is null
            ? await FetchAsync("/creator/v1/creators/search", TimeSpan.FromMinutes(15), ct,
                JsonSerializer.Serialize(new { keyword = keyword ?? "", count = 12 }))
            : Read(await FetchAsync(QueryHelpers.AddQueryString("/creator/v1/creators/insights",
                new Dictionary<string, string?> { ["category_id"] = await InsightsCategoryAsync(category, ct),
                    ["keyword"] = keyword, ["limit"] = "10" }), TimeSpan.FromMinutes(15), ct), "items");
        return Items(data).Select(item => MapCreator(item, category is not null))
            .Where(item => !string.IsNullOrWhiteSpace(item.Handle)).DistinctBy(item => item.Handle, StringComparer.OrdinalIgnoreCase).ToArray();
    }

    public async Task<Creator> CreatorAsync(string handle, CancellationToken ct) =>
        MapCreator(await FetchAsync($"/creator/v1/creators/{handle}/affiliate", TimeSpan.FromMinutes(15), ct), false, handle);

    private static Creator MapCreator(JsonElement item, bool estimated, string? handle = null) =>
        new(Str(item, "handle") ?? handle, Str(item, "nickname"), Str(item, "avatar_url"), Amount(item, "follower_count"),
            Amount(item, "gmv"), Str(item, "gmv_range"), Amount(item, "units_sold"), Str(item, "units_sold_range"),
            Strings(item, "categories"), estimated, Amount(item, "video_avg_views"), Str(item, "commission_rate_range"));

    private static JsonElement.ArrayEnumerator Items(JsonElement data) =>
        data.ValueKind == JsonValueKind.Array ? data.EnumerateArray() : throw new JsonException("Invalid TikToday result list.");

    private static string[] Strings(JsonElement item, string key) => Read(item, key) is { ValueKind: JsonValueKind.Array } list
        ? list.EnumerateArray().Where(value => value.ValueKind == JsonValueKind.String).Select(value => value.GetString()!).ToArray() : [];

    public async Task<Category[]> CategoriesAsync(CancellationToken ct)
    {
        var data = await FetchAsync($"products/affiliate/categories?tab={Ranking}", TimeSpan.FromHours(1), ct);
        if (data.ValueKind != JsonValueKind.Array) throw new JsonException("Invalid TikToday categories.");
        var categories = new List<Category>();
        foreach (var ranking in data.EnumerateArray())
            if (Str(ranking, "tab") == Ranking)
                AddCategories(Read(ranking, "categories"), null, categories);
        return categories.DistinctBy(category => category.Id).ToArray();
    }

    public async Task<SearchResult> SearchAsync(string? keyword, string? category, string? cursor,
        bool cheapest, bool includeDetails, CancellationToken ct)
    {
        if (category is null)
        {
            var matches = await FetchAsync("products/search", TimeSpan.FromMinutes(10), ct,
                JsonSerializer.Serialize(new { query = keyword, limit = 20 }));
            return new SearchResult(SortProducts(Products(matches, null, false), cheapest).ToArray(), null, false);
        }

        var offset = cursor is null ? 0 : int.Parse(cursor, CultureInfo.InvariantCulture);
        var limit = includeDetails ? 8 : 20;
        var ranking = await RankedProductsAsync(category, ct);
        var comparer = CultureInfo.GetCultureInfo("vi-VN").CompareInfo;
        var matchesByCategory = SortProducts(ranking.Where(product => string.IsNullOrEmpty(keyword) ||
            comparer.IndexOf(product.Title, keyword, CompareOptions.IgnoreCase | CompareOptions.IgnoreNonSpace) >= 0), cheapest)
            .Skip(offset).Take(limit + 1).ToArray();
        var products = matchesByCategory.Take(limit).ToArray();

        // The ranking omits reviews. Fetch details only when the current filter asks for them.
        if (includeDetails)
        {
            using var detailBudget = CancellationTokenSource.CreateLinkedTokenSource(ct);
            detailBudget.CancelAfter(TimeSpan.FromSeconds(18));
            for (var i = 0; i < products.Length; i++)
            {
                try
                {
                    var product = products[i];
                    var detail = await FetchAsync($"products/{product.Id}/details", TimeSpan.FromHours(1), detailBudget.Token);
                    products[i] = product with { Rating = Amount(detail, "rating"), ReviewCount = Count(detail, "review_count") };
                }
                catch (HttpRequestException error) when (error.StatusCode == HttpStatusCode.TooManyRequests) { break; }
                catch (OperationCanceledException) when (detailBudget.IsCancellationRequested && !ct.IsCancellationRequested) { break; }
                catch (HttpRequestException error) when (error.StatusCode is HttpStatusCode.NotFound or >= HttpStatusCode.InternalServerError) { }
                catch (OperationCanceledException) when (!ct.IsCancellationRequested) { }
            }
        }

        var next = matchesByCategory.Length > limit ? (offset + limit).ToString(CultureInfo.InvariantCulture) : null;
        return new SearchResult(products, next,
            includeDetails && products.Any(product => product.Rating is null || product.ReviewCount is null));
    }

    private async Task<Product[]> RankedProductsAsync(string category, CancellationToken ct)
    {
        var products = new List<Product>();
        var offset = 0;
        while (offset <= 10000)
        {
            var path = FormattableString.Invariant($"products/affiliate?tab={Ranking}&category_id={category}&offset={offset}&limit=50");
            var ranked = await FetchAsync(path, TimeSpan.FromMinutes(15), ct);
            var items = Read(ranked, "items");
            var updatedAt = DateTimeOffset.TryParse(Str(ranked, "updated_at"), CultureInfo.InvariantCulture,
                DateTimeStyles.AssumeUniversal, out var timestamp) ? timestamp : (DateTimeOffset?)null;
            products.AddRange(Products(items, updatedAt, true));
            var itemCount = items.GetArrayLength();
            offset += itemCount;
            if (itemCount == 0 || offset >= (Count(ranked, "total") ?? offset)) break;
        }
        return products.DistinctBy(product => product.Id).ToArray();
    }

    private static IEnumerable<Product> SortProducts(IEnumerable<Product> products, bool cheapest) =>
        cheapest ? products.OrderBy(product => product.MinPrice ?? decimal.MaxValue).ThenByDescending(product => product.Sold) : products;

    private async Task<JsonElement> FetchAsync(string path, TimeSpan lifetime, CancellationToken ct, string? body = null)
    {
        var cacheKey = (typeof(TikTodayCatalog), path, body);
        if (cache.TryGetValue(cacheKey, out JsonElement cached)) return cached;

        // Space request starts by one second to stay within the free key's per-minute limit.
        await RequestGate.WaitAsync(ct);
        try
        {
            var delay = nextRequest - DateTimeOffset.UtcNow;
            if (delay > TimeSpan.Zero) await Task.Delay(delay, ct);
            nextRequest = DateTimeOffset.UtcNow.AddMilliseconds(1050);
        }
        finally { RequestGate.Release(); }

        using var request = new HttpRequestMessage(body is null ? HttpMethod.Get : HttpMethod.Post, path);
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", ApiKey);
        if (body is not null) request.Content = new StringContent(body, System.Text.Encoding.UTF8, "application/json");
        using var response = await client.SendAsync(request, ct);
        RememberQuota(response);
        response.EnsureSuccessStatusCode();
        await using var stream = await response.Content.ReadAsStreamAsync(ct);
        using var document = await JsonDocument.ParseAsync(stream, cancellationToken: ct);
        var data = Read(document.RootElement, "data");
        if (Str(document.RootElement, "code") != "OK" || data.ValueKind is not (JsonValueKind.Object or JsonValueKind.Array))
            throw new JsonException("Invalid TikToday response.");
        return cache.Set(cacheKey, data.Clone(), lifetime);
    }

    private static void AddCategories(JsonElement items, string? parentId, List<Category> categories)
    {
        if (items.ValueKind != JsonValueKind.Array) throw new JsonException("Invalid TikToday categories.");
        foreach (var item in items.EnumerateArray())
        {
            var id = Str(item, "id");
            var name = Str(item, "name");
            if (!IsProductId(id) || string.IsNullOrWhiteSpace(name)) continue;
            categories.Add(new Category(id!, parentId, name));
            var children = Read(item, "subcategories");
            if (children.ValueKind == JsonValueKind.Array) AddCategories(children, id, categories);
        }
    }

    private static IEnumerable<Product> Products(JsonElement items, DateTimeOffset? updatedAt, bool monthlySales)
    {
        if (items.ValueKind != JsonValueKind.Array) throw new JsonException("Invalid TikToday products.");
        foreach (var item in items.EnumerateArray())
        {
            var id = Str(item, "product_id");
            var title = Str(item, "title");
            if (!IsProductId(id) || string.IsNullOrWhiteSpace(title)) continue;

            var price = Amount(item, "price") ?? SearchPrice(Read(item, "price")) ?? Amount(item, "min_price");
            var shop = Read(item, "shop");
            if (shop.ValueKind != JsonValueKind.Object) shop = Read(item, "seller");
            yield return new Product(id, title, $"https://shop.tiktok.com/view/product/{id}?region=VN&locale=vi-VN",
                Str(shop, "name") ?? Str(item, "shop_name"), price, Amount(item, "max_price"),
                Amount(item, monthlySales ? "sales" : "sold_count"), null,
                Amount(item, "rating"), Count(item, "review_count"), null, updatedAt, Str(item, "image_url"), monthlySales,
                CommissionRate: Amount(item, "commission_rate"), EstimatedRevenue: Amount(item, "revenue"));
        }
    }

    private static decimal? SearchPrice(JsonElement price)
    {
        if (Str(price, "currency") is not (null or "VND")) return null;
        return Amount(price, "sale_price") ??
            (decimal.TryParse(Str(price, "sale_price_text")?.Replace(".", "").TrimEnd('₫', 'đ', ' '),
                NumberStyles.None, CultureInfo.InvariantCulture, out var value) ? value : null);
    }

    private static bool IsProductId(string? id) => id is { Length: > 0 and <= 32 } && id.All(char.IsAsciiDigit);
    private static JsonElement Read(JsonElement item, string name) =>
        item.ValueKind == JsonValueKind.Object && item.TryGetProperty(name, out var value) ? value : default;
    private static string? Str(JsonElement item, string name) => Read(item, name) switch
    {
        { ValueKind: JsonValueKind.String } value => value.GetString(),
        { ValueKind: JsonValueKind.Number } value => value.GetRawText(),
        _ => null
    };
    private static decimal? Amount(JsonElement item, string name) =>
        decimal.TryParse(Str(item, name), NumberStyles.Float, CultureInfo.InvariantCulture, out var amount) && amount >= 0
            ? amount : null;
    private static int? Count(JsonElement item, string name) =>
        int.TryParse(Str(item, name), NumberStyles.None, CultureInfo.InvariantCulture, out var count) ? count : null;

    public sealed record Category(string Id, string? ParentId, string Name);
    public sealed record QuotaStatus(int Remaining, DateTimeOffset CheckedAt, DateTimeOffset? ResetAt);
    public sealed record Video(string? Id, string? Description, string? Handle, decimal? CreatedAt, decimal? Views, decimal? Likes, bool IsAd);
    public sealed record Creator(string? Handle, string? Nickname, string? AvatarUrl, decimal? Followers, decimal? Gmv,
        string? GmvRange, decimal? Sold, string? SoldRange, string[] Categories, bool Estimated, decimal? AverageViews, string? CommissionRange);
    public sealed record ProductSnapshot(JsonElement Details, JsonElement? Insights, DateTimeOffset RetrievedAt);
    public sealed record SearchResult(Product[] Products, string? Cursor, bool RatingsIncomplete);
}
