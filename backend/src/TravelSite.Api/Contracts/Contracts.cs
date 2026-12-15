using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using TravelSite.Application.Articles;
using TravelSite.Application.Auth;

namespace TravelSite.Api.Contracts;

// Dữ liệu frontend gửi lên và nhận về. Thuộc tính kiểm tra ([Required], [StringLength]...)
// được [ApiController] tự kiểm tra trước khi vào controller; sai thì trả 400.

public sealed record ErrorResponse(int Status, string Message);

// ---------- Auth ----------
public sealed class RegisterRequest
{
    [Required(ErrorMessage = "Vui lòng nhập email")]
    [EmailAddress(ErrorMessage = "Email không hợp lệ")]
    [StringLength(256)]
    public string Email { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng nhập mật khẩu")]
    [StringLength(100, MinimumLength = 8, ErrorMessage = "Mật khẩu phải từ 8 đến 100 ký tự")]
    public string Password { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng nhập tên hiển thị")]
    [StringLength(100, MinimumLength = 2, ErrorMessage = "Tên hiển thị từ 2 đến 100 ký tự")]
    public string DisplayName { get; set; } = "";
}

public sealed class LoginRequest
{
    [Required(ErrorMessage = "Vui lòng nhập email")]
    public string Email { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng nhập mật khẩu")]
    public string Password { get; set; } = "";
}

/// <summary>Refresh token không nằm ở đây mà nằm trong cookie httpOnly.</summary>
public sealed record AuthResponse(string AccessToken, DateTime AccessTokenExpiresAt, UserAccess User);

// ---------- Bài viết ----------
public sealed class ArticleSaveRequest
{
    [Required(ErrorMessage = "Vui lòng nhập tiêu đề")]
    [StringLength(300, MinimumLength = 5, ErrorMessage = "Tiêu đề từ 5 đến 300 ký tự")]
    public string Title { get; set; } = "";

    [StringLength(200)]
    public string? Slug { get; set; }

    [StringLength(1000)]
    public string? Summary { get; set; }

    /// <summary>Mảng khối nội dung: [{ "type": "paragraph", "text": "..." }, ...]</summary>
    public JsonElement Content { get; set; }

    [StringLength(1000)]
    public string? CoverImageUrl { get; set; }

    [Range(1, int.MaxValue)]
    public int? CategoryId { get; set; }

    public bool? IsFeatured { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Vui lòng chọn khu vực")]
    public int? LocationId { get; set; }

    public ProductReview? Review { get; set; }

    [Range(-90, 90)]
    public double? Latitude { get; set; }

    [Range(-180, 180)]
    public double? Longitude { get; set; }

    [StringLength(500)]
    public string? ChangeNote { get; set; }

    public bool IsPublicNote { get; set; }

    /// <summary>Base64 của RowVer lấy lúc mở bài; bắt buộc khi sửa.</summary>
    public string? RowVer { get; set; }
}

public sealed class SetStatusRequest
{
    [Range(0, 2, ErrorMessage = "Trạng thái không hợp lệ")]
    public byte Status { get; set; }
    public string? RowVer { get; set; }
}

public sealed class SaveCategoryRequest
{
    public bool? IsReviewCategory { get; set; }

    [Required, StringLength(100, MinimumLength = 2)]
    public string Name { get; set; } = "";

    [StringLength(100)]
    public string? Slug { get; set; }

    [StringLength(300)]
    public string? Description { get; set; }

    [Range(0, 9999)]
    public int SortOrder { get; set; } = 100;

    public bool IsActive { get; set; } = true;
}

public sealed class ArticlePlaceRequest
{
    public long PlaceId { get; set; }

    [Range(1, 2)]
    public byte Relation { get; set; } = 1;

    [StringLength(500)]
    public string? Note { get; set; }
}

public sealed class SetPlacesRequest
{
    public List<ArticlePlaceRequest> Places { get; set; } = [];
}

// ---------- Đánh giá, bình luận ----------
public sealed class RateRequest
{
    [Range(1, 5, ErrorMessage = "Điểm phải từ 1 đến 5")]
    public byte Score { get; set; }
}

public sealed class CreateCommentRequest
{
    [Required(ErrorMessage = "Vui lòng nhập nội dung")]
    [StringLength(4000, MinimumLength = 1, ErrorMessage = "Bình luận tối đa 4000 ký tự")]
    public string Content { get; set; } = "";

    public long? ParentId { get; set; }
}

// ---------- Quản trị người dùng ----------
public sealed class SetRolesRequest
{
    [Required, MinLength(1, ErrorMessage = "Chọn ít nhất một vai trò")]
    public List<string> Roles { get; set; } = [];
}

public sealed class SetActiveRequest
{
    public bool IsActive { get; set; }
}
