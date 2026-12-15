using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Api.Contracts;
using TravelSite.Application.Articles;
using TravelSite.Application.Common;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers.Admin;

/// <summary>Quản lý bài viết. Cả controller cần quyền article.manage; xuất bản cần thêm article.publish.</summary>
[ApiController]
[Authorize(Policy = Permissions.ArticleManage)]
[Route("api/v1/admin/articles")]
public sealed class ArticlesAdminController(ArticleService articles) : ControllerBase
{
    [HttpGet]
    public Task<PagedResult<ArticleListItem>> List(
        [FromQuery] string? q,
        [FromQuery] byte? status,
        [FromQuery] string? category,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        [FromQuery] bool? reviewOnly = null) =>
        articles.ListForAdminAsync(q, status, category, page, pageSize, reviewOnly);

    [HttpGet("{id:long}")]
    public Task<ArticleEditItem> Get(long id) => articles.GetForEditAsync(id);

    [HttpPost]
    public Task<ArticleSaveResult> Create(ArticleSaveRequest req) => articles.CreateAsync(ToCommand(req));

    [HttpPut("{id:long}")]
    public Task<ArticleSaveResult> Update(long id, ArticleSaveRequest req) => articles.UpdateAsync(id, ToCommand(req));

    [Authorize(Policy = Permissions.ArticlePublish)]
    [HttpPost("{id:long}/status")]
    public Task<ArticleStatusResult> SetStatus(long id, SetStatusRequest req) => articles.SetStatusAsync(id, req.Status, req.RowVer);

    [HttpPut("{id:long}/places")]
    public async Task<IActionResult> SetPlaces(long id, SetPlacesRequest req)
    {
        await articles.SetPlacesAsync(id, req.Places.Select(p => new ArticlePlaceInput(p.PlaceId, p.Relation, p.Note)));
        return NoContent();
    }

    private static ArticleSaveCommand ToCommand(ArticleSaveRequest r) => new(
        r.Title, r.Slug, r.Summary, r.Content, r.CoverImageUrl, r.LocationId,
        r.Latitude, r.Longitude, r.ChangeNote, r.IsPublicNote, r.RowVer, r.CategoryId, r.IsFeatured, r.Review);
}
