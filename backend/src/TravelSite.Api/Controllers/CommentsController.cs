using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Application.Comments;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/comments")]
public sealed class CommentsController(CommentService comments) : ControllerBase
{
    /// <summary>Chủ bình luận hoặc người có quyền comment.moderate mới xoá được (procedure kiểm tra).</summary>
    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id)
    {
        await comments.DeleteAsync(id);
        return NoContent();
    }

    [HttpPost("{id:long}/like")]
    public Task<LikeResult> ToggleLike(long id) => comments.ToggleLikeAsync(id);
}
