using System.Data;
using Dapper;
using TravelSite.Data.Models;

namespace TravelSite.Data.Repositories;

public sealed class CommentRepository(DbConnectionFactory db)
{
    private const CommandType Proc = CommandType.StoredProcedure;

    public async Task<CommentPage> ListAsync(long articleId, long? beforeId, int pageSize, long? viewerId)
    {
        using var conn = db.Create();
        using var result = await conn.QueryMultipleAsync("dbo.usp_Comment_List",
            new { ArticleId = articleId, BeforeId = beforeId, PageSize = pageSize, ViewerId = viewerId },
            commandType: Proc);

        var roots = (await result.ReadAsync<CommentItem>()).ToList();
        var replies = (await result.ReadAsync<CommentItem>()).ToList();

        // Gắn câu trả lời vào đúng bình luận gốc
        var byId = roots.ToDictionary(c => c.Id);
        foreach (var reply in replies)
        {
            if (reply.ParentId is long parentId && byId.TryGetValue(parentId, out var root))
                root.Replies.Add(reply);
        }

        return new CommentPage
        {
            Items = roots,
            NextCursor = roots.Count == pageSize ? roots[^1].Id : null
        };
    }

    public async Task<CommentItem> CreateAsync(long articleId, long userId, long? parentId, string content)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<CommentItem>("dbo.usp_Comment_Create",
            new { ArticleId = articleId, UserId = userId, ParentId = parentId, Content = content },
            commandType: Proc);
    }

    public async Task DeleteAsync(long commentId, long userId, bool canModerate)
    {
        using var conn = db.Create();
        await conn.ExecuteAsync("dbo.usp_Comment_Delete",
            new { CommentId = commentId, UserId = userId, CanModerate = canModerate }, commandType: Proc);
    }

    public async Task<LikeResult> ToggleLikeAsync(long commentId, long userId)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<LikeResult>("dbo.usp_Comment_ToggleLike",
            new { CommentId = commentId, UserId = userId }, commandType: Proc);
    }

    public async Task<ModerationPage> ListForModerationAsync(long? beforeId, int pageSize)
    {
        pageSize = Math.Clamp(pageSize, 1, 100);
        using var conn = db.Create();
        var rows = (await conn.QueryAsync<ModerationComment>("dbo.usp_Comment_ListForModeration",
            new { BeforeId = beforeId, PageSize = pageSize + 1 }, commandType: Proc)).AsList();
        return rows.Count > pageSize
            ? new ModerationPage(rows.GetRange(0, pageSize), rows[pageSize - 1].Id)
            : new ModerationPage(rows, null);
    }
}
