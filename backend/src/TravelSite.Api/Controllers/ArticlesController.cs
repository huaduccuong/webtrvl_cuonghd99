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
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 12) =>
        articles.ListPublishedAsync(location, q, page, pageSize);

    [HttpGet("{slug}")]
    public Task<ArticleDetail> Get(string slug) => articles.GetPublishedAsync(slug);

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
