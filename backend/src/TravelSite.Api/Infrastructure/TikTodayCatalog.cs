using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Text.Json;
using Microsoft.Extensions.Caching.Memory;
using Product = TravelSite.Api.Controllers.Admin.TikTokProductsController.Product;

namespace TravelSite.Api.Infrastructure;

public sealed class TikTodayCatalog(HttpClient client, IConfiguration configuration, IMemoryCache cache)
{
    private const string Ranking = "bestsellers";
    private static readonly SemaphoreSlim RequestGate = new(1);
    private static DateTimeOffset nextRequest;
    private string ApiKey => configuration["TikTokCatalog:TikTodayApiKey"]?.Trim() ?? "";
    public bool IsConfigured => ApiKey.Length > 0;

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

            var price = monthlySales ? Amount(item, "price") : SearchPrice(Read(item, "price"));
            var shop = Read(item, monthlySales ? "shop" : "seller");
            yield return new Product(id, title, $"https://shop.tiktok.com/view/product/{id}?region=VN&locale=vi-VN",
                Str(shop, "name"), price, null, Amount(item, monthlySales ? "sales" : "sold_count"), null,
                Amount(item, "rating"), Count(item, "review_count"), null, updatedAt, Str(item, "image_url"), monthlySales);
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
    public sealed record SearchResult(Product[] Products, string? Cursor, bool RatingsIncomplete);
}
