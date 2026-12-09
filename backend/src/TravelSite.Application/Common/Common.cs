using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace TravelSite.Application.Common;

/// <summary>Lỗi nghiệp vụ có sẵn mã HTTP; middleware đổi thành response JSON.</summary>
public sealed class AppException(int statusCode, string message) : Exception(message)
{
    public int StatusCode { get; } = statusCode;

    public static AppException NotFound(string message) => new(404, message);
    public static AppException BadRequest(string message) => new(400, message);
    public static AppException Unauthorized(string message) => new(401, message);
    public static AppException Forbidden(string message) => new(403, message);
}

/// <summary>Người dùng của request hiện tại (đọc từ access token).</summary>
public interface ICurrentUser
{
    bool IsAuthenticated { get; }
    long Id { get; }
    bool HasPermission(string permission);
}

/// <summary>Tên quyền dùng chung cho API; frontend có file permissions.ts trùng tên.</summary>
public static class Permissions
{
    public const string ArticleManage = "article.manage";
    public const string ArticlePublish = "article.publish";
    public const string PlaceManage = "place.manage";
    public const string CommentModerate = "comment.moderate";
    public const string UserManage = "user.manage";

    public static readonly string[] All =
        [ArticleManage, ArticlePublish, PlaceManage, CommentModerate, UserManage];
}

public static partial class TextHelper
{
    [GeneratedRegex("[^a-z0-9]+")]
    private static partial Regex NonAlphaNumeric();

    [GeneratedRegex("\\s+")]
    private static partial Regex MultiSpace();

    /// <summary>Bỏ dấu tiếng Việt, chữ thường: "Đà Lạt" -> "da lat".</summary>
    public static string RemoveDiacritics(string? text)
    {
        if (string.IsNullOrWhiteSpace(text)) return "";

        var normalized = text.Trim().ToLowerInvariant()
            .Replace('đ', 'd')
            .Normalize(NormalizationForm.FormD);

        var sb = new StringBuilder(normalized.Length);
        foreach (var ch in normalized)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark)
                sb.Append(ch);
        }

        return MultiSpace().Replace(sb.ToString().Normalize(NormalizationForm.FormC), " ");
    }

    /// <summary>Tạo slug cho URL: "Review hồ Tuyền Lâm" -> "review-ho-tuyen-lam".</summary>
    public static string Slugify(string? text)
    {
        var slug = NonAlphaNumeric().Replace(RemoveDiacritics(text), "-").Trim('-');
        return slug.Length > 200 ? slug[..200].TrimEnd('-') : slug;
    }
}
