using TravelSite.Application.Common;
using TravelSite.Data.Models;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Comments;

public sealed class CommentService(CommentRepository comments, ICurrentUser currentUser)
{
    public Task<CommentPage> ListAsync(long articleId, long? beforeId, int pageSize)
    {
        long? viewerId = currentUser.IsAuthenticated ? currentUser.Id : null;
        return comments.ListAsync(articleId, beforeId, pageSize, viewerId);
    }

    public Task<CommentItem> CreateAsync(long articleId, long? parentId, string content) =>
        comments.CreateAsync(articleId, currentUser.Id, parentId, content.Trim());

    /// <summary>Chủ bình luận tự xoá được; người có quyền kiểm duyệt xoá được của người khác (procedure kiểm tra).</summary>
    public Task DeleteAsync(long commentId) =>
        comments.DeleteAsync(commentId, currentUser.Id, currentUser.HasPermission(Permissions.CommentModerate));

    public Task<LikeResult> ToggleLikeAsync(long commentId) =>
        comments.ToggleLikeAsync(commentId, currentUser.Id);

    public Task<ModerationPage> ListForModerationAsync(long? beforeId, int pageSize) =>
        comments.ListForModerationAsync(beforeId, pageSize);
}
