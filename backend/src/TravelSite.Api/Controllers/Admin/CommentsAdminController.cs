using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TravelSite.Application.Comments;
using TravelSite.Application.Common;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers.Admin;

[ApiController]
[Authorize(Policy = Permissions.CommentModerate)]
[Route("api/v1/admin/comments")]
public sealed class CommentsAdminController(CommentService comments) : ControllerBase
{
    [HttpGet]
    public Task<ModerationPage> List([FromQuery] long? beforeId, [FromQuery] int pageSize = 20) =>
        comments.ListForModerationAsync(beforeId, pageSize);
}
