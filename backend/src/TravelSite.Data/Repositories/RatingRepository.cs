using System.Data;
using Dapper;
using TravelSite.Data.Models;

namespace TravelSite.Data.Repositories;

public sealed class RatingRepository(DbConnectionFactory db)
{
    private const CommandType Proc = CommandType.StoredProcedure;

    public async Task<RatingSummary?> GetSummaryAsync(long articleId, long? userId)
    {
        using var conn = db.Create();
        return await conn.QuerySingleOrDefaultAsync<RatingSummary>("dbo.usp_Rating_GetSummary",
            new { ArticleId = articleId, UserId = userId }, commandType: Proc);
    }

    public async Task<RatingSummary> UpsertAsync(long articleId, long userId, byte score)
    {
        using var conn = db.Create();
        return await conn.QuerySingleAsync<RatingSummary>("dbo.usp_Rating_Upsert",
            new { ArticleId = articleId, UserId = userId, Score = score }, commandType: Proc);
    }
}
