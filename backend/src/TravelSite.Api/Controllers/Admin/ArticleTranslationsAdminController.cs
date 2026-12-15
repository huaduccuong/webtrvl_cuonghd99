using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Application.Articles;
using TravelSite.Application.Common;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers.Admin;

[ApiController]
[Authorize(Policy = Permissions.ArticleManage)]
[Route("api/v1/admin/articles/{id:long}/translations/{language}")]
public sealed class ArticleTranslationsAdminController(ArticleTranslationService translations) : ControllerBase
{
    [HttpGet]
    public Task<TranslationWorkspace> Get(long id, string language) => translations.GetAsync(id, language);

    [HttpPut]
    public Task<ArticleTranslationItem> Save(long id, string language, TranslationSaveRequest request) =>
        translations.SaveAsync(id, language, request.Title, request.Summary, request.Content, request.SourceVersion, request.RowVer);

    [HttpPost("generate")]
    public Task<GeneratedTranslation> Generate(long id, string language, CancellationToken cancellationToken) =>
        translations.GenerateAsync(id, language, cancellationToken);

    [Authorize(Policy = Permissions.ArticlePublish)]
    [HttpPut("publication")]
    public Task<ArticleTranslationItem> SetPublished(long id, string language, TranslationPublicationRequest request) =>
        translations.SetPublishedAsync(id, language, request.Published, request.RowVer);
}

public sealed class TranslationSaveRequest
{
    [Required, StringLength(300)]
    public string Title { get; set; } = "";
    [StringLength(1000)]
    public string? Summary { get; set; }
    public JsonElement Content { get; set; }
    [Range(1, int.MaxValue)]
    public int SourceVersion { get; set; }
    public string? RowVer { get; set; }
}

public sealed class TranslationPublicationRequest
{
    public bool Published { get; set; }
    [Required]
    public string RowVer { get; set; } = "";
}
