using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Application.Articles;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/bookmarks")]
public sealed class BookmarksController(ArticleService articles) : ControllerBase
{
    [HttpGet]
    public Task<PagedResult<ArticleListItem>> List([FromQuery] int page = 1, [FromQuery] int pageSize = 12,
        [FromQuery] string? lang = null, [FromQuery] string? q = null) =>
        articles.ListBookmarksAsync(page, pageSize, lang, q);

    [HttpGet("{articleId:long}")]
    public Task<bool> IsSaved(long articleId) => articles.IsBookmarkedAsync(articleId);

    [HttpPut("{articleId:long}")]
    public async Task<IActionResult> Save(long articleId)
    {
        await articles.SetBookmarkAsync(articleId, saved: true);
        return NoContent();
    }

    [HttpDelete("{articleId:long}")]
    public async Task<IActionResult> Remove(long articleId)
    {
        await articles.SetBookmarkAsync(articleId, saved: false);
        return NoContent();
    }
}
