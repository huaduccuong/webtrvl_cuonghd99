using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Api.Contracts;
using TravelSite.Application.Articles;
using TravelSite.Application.Common;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers;

[ApiController]
public sealed class CategoriesController(ArticleService articles) : ControllerBase
{
    [HttpGet("api/v1/categories")]
    public Task<IReadOnlyList<CategoryItem>> List() => articles.ListCategoriesAsync();

    [HttpGet("api/v1/categories/{slug}")]
    public Task<CategoryItem> Get(string slug) => articles.GetCategoryAsync(slug);

    [Authorize(Policy = Permissions.ArticleManage)]
    [HttpGet("api/v1/admin/categories")]
    public Task<IReadOnlyList<CategoryItem>> ListForAdmin() => articles.ListCategoriesAsync(includeInactive: true);

    [Authorize(Policy = Permissions.ArticlePublish)]
    [HttpPost("api/v1/admin/categories")]
    public Task<CategoryItem> Create(SaveCategoryRequest req) =>
        articles.SaveCategoryAsync(null, req.Name, req.Slug, req.Description, req.SortOrder, req.IsActive, req.IsReviewCategory);

    [Authorize(Policy = Permissions.ArticlePublish)]
    [HttpPut("api/v1/admin/categories/{id:int}")]
    public Task<CategoryItem> Update(int id, SaveCategoryRequest req) =>
        articles.SaveCategoryAsync(id, req.Name, req.Slug, req.Description, req.SortOrder, req.IsActive, req.IsReviewCategory);
}
