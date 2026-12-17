using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Api.Contracts;
using TravelSite.Application.Articles;
using TravelSite.Application.Comments;
using TravelSite.Application.Ratings;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers;

/// <summary>API công khai cho người đọc: bài viết, đánh giá, bình luận theo bài.</summary>
[ApiController]
[Route("api/v1/articles")]
public sealed class ArticlesController(
    ArticleService articles,
    RatingService ratings,
    CommentService comments) : ControllerBase
{
    [HttpGet]
    public Task<PagedResult<ArticleListItem>> List(
        [FromQuery] string? location,
        [FromQuery] string? q,
        [FromQuery] string? category,
        [FromQuery] bool featured = false,
        [FromQuery] string? sort = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 12,
        [FromQuery] string? lang = null,
        [FromQuery] bool? reviewOnly = null,
        [FromQuery] bool vouchersOnly = false,
        [FromQuery] bool homeFeatured = false) =>
        homeFeatured
            ? articles.ListPublishedAsync(null, null, null, false, null, page, pageSize, lang, reviewOnly: true, homeFeatured: true)
            : articles.ListPublishedAsync(location, q, category, featured, sort, page, pageSize, lang, reviewOnly, vouchersOnly);

    [HttpGet("{slug}")]
    public async Task<ArticleDetail> Get(string slug, [FromQuery] string? lang)
    {
        var article = await articles.GetPublishedAsync(slug, lang);
        Response.Headers.ContentLanguage = article.ContentLanguage;
        return article;
    }

    [HttpGet("{id:long}/updates")]
    public Task<IReadOnlyList<ArticleUpdateItem>> Updates(long id) => articles.GetUpdatesAsync(id);

    // ---------- Đánh giá ----------
    [HttpGet("{id:long}/ratings/summary")]
    public Task<RatingSummary> GetRatingSummary(long id) => ratings.GetSummaryAsync(id);

    [Authorize]
    [HttpPut("{id:long}/ratings/me")]
    public Task<RatingSummary> Rate(long id, RateRequest req) => ratings.RateAsync(id, req.Score);

    // ---------- Bình luận ----------
    [HttpGet("{id:long}/comments")]
    public Task<CommentPage> ListComments(long id, [FromQuery] long? beforeId, [FromQuery] int pageSize = 20) =>
        comments.ListAsync(id, beforeId, pageSize);

    [Authorize]
    [HttpPost("{id:long}/comments")]
    public Task<CommentItem> CreateComment(long id, CreateCommentRequest req) =>
        comments.CreateAsync(id, req.ParentId, req.Content);
}
