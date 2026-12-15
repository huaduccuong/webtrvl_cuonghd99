using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Application.Common;
using TravelSite.Data.Repositories;

namespace TravelSite.Api.Controllers;

public sealed record HomeSection(string Kind, bool Enabled, string? Title, string? Description,
    string? ImageUrl, string? CategorySlug, int? Limit);

public sealed record HomeLayoutDocument(int Revision, HomeSection[] Sections);

[ApiController]
public sealed class HomeLayoutController(HomeLayoutRepository layouts) : ControllerBase
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    [HttpGet("api/v1/home-layout")]
    public async Task<HomeLayoutDocument> Get() => ToDocument(await layouts.GetAsync());

    [Authorize(Policy = Permissions.ArticlePublish)]
    [HttpPut("api/v1/admin/home-layout")]
    public async Task<HomeLayoutDocument> Save(HomeLayoutDocument document)
    {
        if (document.Revision < 1 || document.Sections.Length is < 1 or > 12 ||
            !document.Sections.Any(section => section is { Enabled: true }))
            throw AppException.BadRequest("Bố cục cần từ 1 đến 12 phần và ít nhất một phần đang hiển thị.");

        var keys = new HashSet<string>(StringComparer.Ordinal);
        foreach (var section in document.Sections)
        {
            if (section is null || section.Kind is not ("hero" or "categories" or "featured" or "latest" or "category") ||
                section.Title?.Length > 100 || section.Description?.Length > 300 || section.Limit is < 1 or > 12)
                throw AppException.BadRequest("Thông tin phần hiển thị không hợp lệ.");
            if (section.Kind == "category" &&
                (section.CategorySlug is null || !Regex.IsMatch(section.CategorySlug, @"\A[a-z0-9][a-z0-9-]{0,99}\z")))
                throw AppException.BadRequest("Vui lòng chọn danh mục sản phẩm cho khối bài viết.");
            if (!keys.Add(section.Kind == "category" ? $"category:{section.CategorySlug}" : section.Kind))
                throw AppException.BadRequest("Một phần hoặc danh mục đang được chọn nhiều lần.");
            if (!string.IsNullOrWhiteSpace(section.ImageUrl) &&
                (section.ImageUrl.Length > 1000 || !Uri.TryCreate(section.ImageUrl, UriKind.Absolute, out var uri)
                    || uri.Scheme != Uri.UriSchemeHttps))
                throw AppException.BadRequest("Địa chỉ ảnh trang chủ phải là URL HTTPS hợp lệ.");
        }

        return ToDocument(await layouts.SaveAsync(JsonSerializer.Serialize(document.Sections, JsonOptions), document.Revision));
    }

    private static HomeLayoutDocument ToDocument(HomeLayoutRow row) =>
        new(row.Revision, JsonSerializer.Deserialize<HomeSection[]>(row.SectionsJson, JsonOptions) ?? []);
}
