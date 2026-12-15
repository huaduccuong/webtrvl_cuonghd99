using System.Text.Json;
using System.Text.Json.Nodes;
using TravelSite.Application.Common;
using TravelSite.Application.Localization;
using TravelSite.Data.Models;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Articles;

public sealed record TranslationWorkspace(ArticleTranslationItem? Draft, int SourceVersion, bool MachineAvailable);

public sealed record GeneratedTranslation(string Title, string? Summary, JsonElement Content, int SourceVersion);

public sealed class ArticleTranslationService(
    ArticleRepository articles, ICurrentUser currentUser, LibreTranslateClient translator)
{
    public async Task<TranslationWorkspace> GetAsync(long id, string language)
    {
        var locale = RequireTarget(language);
        var article = await RequireOriginalAsync(id);
        return new(await articles.GetTranslationAsync(id, locale), article.Version, translator.IsConfigured);
    }

    public Task<ArticleTranslationItem> SaveAsync(long id, string language, string title, string? summary,
        JsonElement content, int sourceVersion, string? rowVer)
    {
        var locale = RequireTarget(language);
        var normalizedTitle = title.Trim();
        if (normalizedTitle.Length is < 1 or > 300)
            throw AppException.BadRequest("Vui lòng nhập tiêu đề bản dịch.");
        ValidateContent(content, forPublication: false);

        return articles.SaveTranslationAsync(id, locale, normalizedTitle,
            string.IsNullOrWhiteSpace(summary) ? null : summary.Trim(), content.GetRawText(),
            sourceVersion, currentUser.Id, rowVer is null ? null : ArticleService.ParseRowVer(rowVer));
    }

    public async Task<ArticleTranslationItem> SetPublishedAsync(long id, string language, bool publish, string rowVer)
    {
        var locale = RequireTarget(language);
        var version = ArticleService.ParseRowVer(rowVer);
        if (publish)
        {
            var draft = await articles.GetTranslationAsync(id, locale) ?? throw AppException.NotFound("Không tìm thấy bản dịch");
            if (!version.AsSpan().SequenceEqual(draft.RowVer))
                throw new AppException(409, "Bản dịch đã thay đổi. Hãy tải lại trước khi xuất bản.");
            ValidateContent(draft.Content, forPublication: true);
        }

        return await articles.SetTranslationPublishedAsync(id, locale, publish, currentUser.Id, version);
    }

    public async Task<GeneratedTranslation> GenerateAsync(long id, string language, CancellationToken cancellationToken)
    {
        var locale = RequireTarget(language);
        var original = await RequireOriginalAsync(id);
        ValidateContent(original.Content, forPublication: true);
        var blocks = JsonNode.Parse(original.ContentJson)!.AsArray();
        var document = new JsonObject { ["title"] = original.Title, ["summary"] = original.Summary };
        var fields = new List<(JsonObject Node, string Key, string Value)>();
        AddField(document, "title", fields);
        AddField(document, "summary", fields);

        foreach (var block in blocks.OfType<JsonObject>())
        {
            AddField(block, "text", fields);
            AddField(block, "caption", fields);
        }

        if (fields.Any(field => field.Value.Length > 10000))
            throw AppException.BadRequest("Một đoạn quá dài để dịch tự động. Hãy chia đoạn hoặc nhập bản dịch thủ công.");

        var result = await translator.TranslateAsync(ArticleLocales.Original, locale,
            fields.Select(field => field.Value).ToArray(), cancellationToken);
        for (var i = 0; i < fields.Count; i++)
            fields[i].Node[fields[i].Key] = result[i];

        return new(document["title"]!.GetValue<string>(), (string?)document["summary"],
            JsonSerializer.SerializeToElement(blocks), original.Version);
    }

    private async Task<ArticleEditItem> RequireOriginalAsync(long id) =>
        await articles.GetForEditAsync(id) ?? throw AppException.NotFound("Không tìm thấy bài gốc");

    private static string RequireTarget(string language)
    {
        var locale = ArticleLocales.Match(language);
        return locale is null or ArticleLocales.Original
            ? throw AppException.BadRequest("Ngôn ngữ đích chưa được hỗ trợ.")
            : locale;
    }

    private static void AddField(JsonObject node, string key, ICollection<(JsonObject, string, string)> fields)
    {
        if (node[key] is JsonValue value && value.TryGetValue<string>(out var text) && !string.IsNullOrWhiteSpace(text))
            fields.Add((node, key, text));
    }

    private static void ValidateContent(JsonElement content, bool forPublication)
    {
        if (content.ValueKind != JsonValueKind.Array || content.GetArrayLength() > 200 || content.GetRawText().Length > 300000)
            throw AppException.BadRequest("Nội dung phải là một mảng tối đa 200 khối.");
        if (forPublication && content.GetArrayLength() == 0)
            throw AppException.BadRequest("Bản dịch cần có nội dung để xuất bản.");

        foreach (var block in content.EnumerateArray())
        {
            var type = ReadField(block, "type");
            var field = type switch
            {
                "paragraph" or "heading" or "tip" or "introduction" or "pros" or "cons" or "verdict" or "affiliate" => "text",
                "image" => "url",
                "video" => "youtubeId",
                _ => throw AppException.BadRequest("Bản dịch có loại khối không hợp lệ.")
            };
            var value = ReadField(block, field);
            if (value is null || (forPublication && string.IsNullOrWhiteSpace(value)))
                throw AppException.BadRequest("Vui lòng hoàn thiện các khối nội dung trước khi xuất bản.");
        }
    }

    private static string? ReadField(JsonElement value, string field) =>
        value.ValueKind == JsonValueKind.Object && value.TryGetProperty(field, out var property)
            && property.ValueKind == JsonValueKind.String ? property.GetString() : null;
}
