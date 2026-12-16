using System.ComponentModel.DataAnnotations;
using System.Data;
using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Api.Infrastructure;
using TravelSite.Application.Common;
using TravelSite.Data;

namespace TravelSite.Api.Controllers.Admin;

[ApiController]
[Authorize(Policy = Permissions.ArticleManage)]
[Route("api/v1/admin/tiktok-products")]
public sealed class TikTokProductsController(
    IConfiguration configuration, IHttpClientFactory clients, DbConnectionFactory database,
    TikTokCreatorConnection creatorConnection, TikTodayCatalog tikToday) : ControllerBase
{
    [HttpGet("categories")]
    public async Task<IActionResult> Categories(CancellationToken ct)
    {
        if (tikToday.IsConfigured)
        {
            try { return Ok(await tikToday.CategoriesAsync(ct)); }
            catch (Exception error) when (IsSourceError(error, ct)) { return TikTodayProblem(error); }
        }

        var sellerToken = configuration["TikTokCatalog:SellerAccessToken"];
        var shopCipher = configuration["TikTokCatalog:ShopCipher"];
        if (!HasTikTokApp() || string.IsNullOrWhiteSpace(sellerToken) || string.IsNullOrWhiteSpace(shopCipher))
            return Problem(statusCode: 503, detail: "Chưa kết nối cây ngành hàng TikTok Shop. Bạn có thể tìm theo mã ngành hàng nếu đã có mã.");

        const string path = "/product/202309/categories";
        var query = new Dictionary<string, string>
        {
            ["shop_cipher"] = shopCipher.Trim(),
            ["locale"] = "vi-VN",
            ["category_version"] = "v2"
        };
        using var request = TikTokRequest(path, query, sellerToken);
        try
        {
            using var response = await clients.CreateClient("TikTokCatalog").SendAsync(request, ct);
            using var document = await ReadResponse(response, ct);
            if (document is null || Str(document.RootElement, "code") != "0")
                return Problem(statusCode: 502, detail: "Không tải được cây ngành hàng TikTok Shop. Kiểm tra quyền của shop Việt Nam.");

            var categories = Read(Read(document.RootElement, "data"), "categories");
            if (categories.ValueKind != JsonValueKind.Array)
                return Problem(statusCode: 502, detail: "TikTok Shop trả dữ liệu ngành hàng không hợp lệ.");
            return Ok(categories.EnumerateArray().Select(item => new
            {
                id = Str(item, "id"),
                parentId = Str(item, "parent_id"),
                name = Str(item, "local_name")
            }).Where(item => !string.IsNullOrWhiteSpace(item.id) && !string.IsNullOrWhiteSpace(item.name))
                .DistinctBy(item => item.id).ToArray());
        }
        catch (Exception error) when (IsSourceError(error, ct))
        {
            return Problem(statusCode: 502, detail: "Không tải được cây ngành hàng TikTok Shop. Vui lòng thử lại.");
        }
    }

    [HttpGet("search")]
    public async Task<IActionResult> Search(
        [FromQuery, StringLength(150)] string? keyword,
        [FromQuery, RegularExpression("^[0-9]{1,32}$")] string? tiktokCategoryId,
        [FromQuery] bool cheapest, [FromQuery, StringLength(300)] string? cursor,
        [FromQuery] bool includeDetails, CancellationToken ct)
    {
        keyword = keyword?.Trim();
        if (string.IsNullOrEmpty(keyword) && tiktokCategoryId is null)
            return Problem(statusCode: 400, detail: "Chọn ngành hàng TikTok Shop hoặc nhập từ khóa.");

        if (tikToday.IsConfigured)
        {
            if (cursor is not null && (!int.TryParse(cursor, NumberStyles.None, CultureInfo.InvariantCulture, out var offset)
                || offset > 10000 || tiktokCategoryId is null))
                return Problem(statusCode: 400, detail: "Trang kết quả không hợp lệ. Hãy tìm lại sản phẩm.");

            try { return Ok(await tikToday.SearchAsync(keyword, tiktokCategoryId, cursor, cheapest, includeDetails, ct)); }
            catch (Exception error) when (IsSourceError(error, ct)) { return TikTodayProblem(error); }
        }

        var accessTradeToken = configuration["TikTokCatalog:AccessTradeToken"];
        var useTikTok = tiktokCategoryId is not null || string.IsNullOrWhiteSpace(accessTradeToken);
        var creatorToken = useTikTok ? await creatorConnection.AccessTokenAsync(ct) : null;
        if (useTikTok && (!HasTikTokApp() || string.IsNullOrWhiteSpace(creatorToken)))
            return Problem(statusCode: 503, detail: "Cần kết nối tài khoản nhà sáng tạo TikTok Shop có quyền đọc sản phẩm affiliate.");

        using var request = useTikTok
            ? TikTokProductRequest(keyword, tiktokCategoryId, cheapest, cursor, creatorToken!)
            : AccessTradeRequest(keyword!, cheapest, cursor, accessTradeToken!);
        var provider = useTikTok ? "TikTok Shop" : "ACCESSTRADE";
        try
        {
            using var response = await clients.CreateClient("TikTokCatalog").SendAsync(request, ct);
            using var document = await ReadResponse(response, ct);
            var responseCode = document is null ? null : Str(document.RootElement, "code");
            if (useTikTok && responseCode is "105001" or "105002" or "105005")
                return Problem(statusCode: 502, detail: "TikTok từ chối quyền đọc sản phẩm. Kiểm tra scope trong Partner Center và kết nối lại tài khoản nhà sáng tạo.");
            if (document is null || (useTikTok && responseCode != "0"))
                return Problem(statusCode: 502, detail: $"{provider} không trả dữ liệu. Kiểm tra quyền truy cập nguồn hoặc thử lại.");

            var data = Read(document.RootElement, "data");
            var results = Read(data, "products");
            if (results.ValueKind != JsonValueKind.Array)
                return Problem(statusCode: 502, detail: "Nguồn sản phẩm trả dữ liệu không hợp lệ.");

            var products = new List<Product>();
            foreach (var item in results.EnumerateArray())
            {
                var id = Str(item, "id");
                var link = Str(item, "detail_link");
                var title = Str(item, "title");
                if (string.IsNullOrWhiteSpace(id) || string.IsNullOrWhiteSpace(title) || !IsTikTokLink(link) ||
                    !string.Equals(Str(item, "sale_region"), "VN", StringComparison.OrdinalIgnoreCase)) continue;

                var price = Read(item, "sales_price");
                if (Str(price, "currency") != "VND") price = default;
                products.Add(new Product(id, title, link!, Str(Read(item, "shop"), "name"),
                    Amount(price, "minimum_amount"), Amount(price, "maximum_amount"), Amount(item, "units_sold"),
                    Read(item, "has_inventory").ValueKind switch
                    {
                        JsonValueKind.True => true, JsonValueKind.False => false, _ => null
                    }, null, null, null, DateTimeOffset.UtcNow, Str(item, "main_image_url")));
            }
            return Ok(new { products = products.DistinctBy(product => product.Id), cursor = Str(data, "next_page_token") });
        }
        catch (Exception error) when (IsSourceError(error, ct))
        {
            return Problem(statusCode: 502, detail: "Không đọc được nguồn sản phẩm. Vui lòng thử lại.");
        }
    }

    private HttpRequestMessage TikTokProductRequest(string? keyword, string? categoryId, bool cheapest,
        string? cursor, string token)
    {
        const string path = "/affiliate_creator/202405/open_collaborations/products/search";
        var query = new Dictionary<string, string>
        {
            ["page_size"] = "20",
            ["sort_field"] = cheapest ? "product_sales_price" : "units_sold",
            ["sort_order"] = cheapest ? "ASC" : "DESC"
        };
        if (!string.IsNullOrEmpty(cursor)) query["page_token"] = cursor;
        var body = new Dictionary<string, object>();
        if (categoryId is not null) body["category"] = new { id = categoryId };
        if (!string.IsNullOrEmpty(keyword)) body["title_keywords"] = new[] { keyword };
        return TikTokRequest(path, query, token, JsonSerializer.Serialize(body));
    }

    private bool HasTikTokApp() =>
        !string.IsNullOrWhiteSpace(configuration["TikTokCatalog:AppKey"]) &&
        !string.IsNullOrWhiteSpace(configuration["TikTokCatalog:AppSecret"]);

    private HttpRequestMessage TikTokRequest(string path, Dictionary<string, string> query, string token, string? body = null)
    {
        var secret = configuration["TikTokCatalog:AppSecret"]!.Trim();
        query["app_key"] = configuration["TikTokCatalog:AppKey"]!.Trim();
        query["timestamp"] = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString(CultureInfo.InvariantCulture);

        var parameters = string.Concat(query.OrderBy(pair => pair.Key, StringComparer.Ordinal)
            .Select(pair => pair.Key + pair.Value));
        var bytes = Encoding.UTF8.GetBytes(secret + path + parameters + body + secret);
        query["sign"] = Convert.ToHexStringLower(HMACSHA256.HashData(Encoding.UTF8.GetBytes(secret), bytes));

        var url = "https://open-api.tiktokglobalshop.com" + path + "?" +
            string.Join("&", query.Select(pair => pair.Key + "=" + Uri.EscapeDataString(pair.Value)));
        var request = new HttpRequestMessage(body is null ? HttpMethod.Get : HttpMethod.Post, url);
        request.Headers.Add("x-tts-access-token", token.Trim());
        if (body is not null) request.Content = new StringContent(body, Encoding.UTF8, "application/json");
        return request;
    }

    private static HttpRequestMessage AccessTradeRequest(string keyword, bool cheapest, string? cursor, string token)
    {
        var sort = cheapest ? "LOW_PRICE" : "BEST_SELLERS";
        var url = $"https://api.accesstrade.vn/v2/tiktokshop_product_feeds?sort_field={sort}&limit=20&title_keywords={Uri.EscapeDataString(keyword)}";
        if (!string.IsNullOrEmpty(cursor)) url += $"&page_token={Uri.EscapeDataString(cursor)}";
        var request = new HttpRequestMessage(HttpMethod.Get, url);
        request.Headers.Authorization = new AuthenticationHeaderValue("Token", token.Trim());
        return request;
    }

    private static async Task<JsonDocument?> ReadResponse(HttpResponseMessage response, CancellationToken ct)
    {
        if (!response.IsSuccessStatusCode) return null;
        await using var stream = await response.Content.ReadAsStreamAsync(ct);
        return await JsonDocument.ParseAsync(stream, cancellationToken: ct);
    }

    private static bool IsSourceError(Exception error, CancellationToken ct) =>
        error is HttpRequestException or JsonException or IOException ||
        error is OperationCanceledException && !ct.IsCancellationRequested;

    private ObjectResult TikTodayProblem(Exception error) => (error as HttpRequestException)?.StatusCode switch
    {
        HttpStatusCode.TooManyRequests => Problem(statusCode: 429,
            detail: "TikToday đã đạt giới hạn gọi API. Vui lòng kiểm tra hạn mức hoặc thử lại sau."),
        HttpStatusCode.NotFound => Problem(statusCode: 404,
            detail: "TikToday chưa có bảng xếp hạng cho ngành hàng này."),
        HttpStatusCode.Unauthorized or HttpStatusCode.Forbidden => Problem(statusCode: 502,
            detail: "Không truy cập được TikToday. Hãy kiểm tra API key và quyền của gói API."),
        _ => Problem(statusCode: 502, detail: "Không đọc được dữ liệu TikToday. Vui lòng thử lại.")
    };

    [HttpGet]
    public async Task<IActionResult> List([FromQuery, Range(1, int.MaxValue)] int categoryId, CancellationToken ct)
    {
        await using var connection = database.Create();
        var rows = await connection.QueryAsync<string>(Command("List", new { categoryId }, ct));
        return Ok(rows.Select(row => JsonSerializer.Deserialize<Product>(row)));
    }

    [HttpPut]
    public async Task<IActionResult> Save([FromQuery, Range(1, int.MaxValue)] int categoryId, Product product, CancellationToken ct)
    {
        if (!IsTikTokLink(product.Link))
            return Problem(statusCode: 400, detail: "Hãy nhập link sản phẩm HTTPS của TikTok Shop.");
        var id = product.Id;
        if (string.IsNullOrWhiteSpace(id))
        {
            var uri = new Uri(product.Link);
            var segments = uri.AbsolutePath.Split('/', StringSplitOptions.RemoveEmptyEntries);
            var last = segments.LastOrDefault();
            id = last is not null && last.Length >= 10 && last.All(char.IsAsciiDigit)
                ? last : Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(uri.GetLeftPart(UriPartial.Path))));
        }
        await using var connection = database.Create();
        await connection.ExecuteAsync(Command("Save", new
        {
            categoryId, productKey = id, productJson = JsonSerializer.Serialize(product with { Id = id })
        }, ct));
        return NoContent();
    }

    [HttpDelete]
    public async Task<IActionResult> Remove([FromQuery, Range(1, int.MaxValue)] int categoryId,
        [FromQuery, Required, StringLength(250)] string id, CancellationToken ct)
    {
        await using var connection = database.Create();
        await connection.ExecuteAsync(Command("Remove", new { categoryId, productKey = id }, ct));
        return NoContent();
    }

    private static CommandDefinition Command(string action, object args, CancellationToken ct) =>
        new($"dbo.TikTokCollection_{action}", args, commandType: CommandType.StoredProcedure, cancellationToken: ct);

    private static bool IsTikTokLink(string? link) =>
        Uri.TryCreate(link, UriKind.Absolute, out var uri) && uri.Scheme == Uri.UriSchemeHttps &&
        uri.IsDefaultPort && uri.UserInfo.Length == 0 &&
        (uri.IdnHost == "tiktok.com" || uri.IdnHost.EndsWith(".tiktok.com", StringComparison.Ordinal) ||
         uri.IdnHost == "tiktokshop.com" || uri.IdnHost.EndsWith(".tiktokshop.com", StringComparison.Ordinal));

    private static JsonElement Read(JsonElement item, string name) =>
        item.ValueKind == JsonValueKind.Object && item.TryGetProperty(name, out var value) ? value : default;

    private static string? Str(JsonElement item, string name)
    {
        var value = Read(item, name);
        return value.ValueKind is JsonValueKind.String or JsonValueKind.Number ? value.ToString() : null;
    }

    private static decimal? Amount(JsonElement item, string name) =>
        decimal.TryParse(Str(item, name), NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var value)
            && value >= 0 ? value : null;

    public sealed record Product(
        [StringLength(250)] string? Id,
        [Required, StringLength(300)] string Title,
        [Required, StringLength(2000)] string Link,
        [StringLength(200)] string? Shop,
        [Range(0, 1000000000000)] decimal? MinPrice,
        [Range(0, 1000000000000)] decimal? MaxPrice,
        [Range(0, 1000000000000)] decimal? Sold,
        bool? InStock,
        [Range(0, 5)] decimal? Rating,
        [Range(0, int.MaxValue)] int? ReviewCount,
        [StringLength(150)] string? Model,
        DateTimeOffset? SeenAt,
        [StringLength(2000)] string? ImageUrl,
        bool? MonthlySales = null);
}
