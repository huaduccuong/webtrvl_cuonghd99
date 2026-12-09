using TravelSite.Application.Common;
using TravelSite.Data.Models;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Ratings;

public sealed class RatingService(RatingRepository ratings, ICurrentUser currentUser)
{
    public async Task<RatingSummary> GetSummaryAsync(long articleId)
    {
        long? viewerId = currentUser.IsAuthenticated ? currentUser.Id : null;
        return await ratings.GetSummaryAsync(articleId, viewerId)
               ?? throw AppException.NotFound("Không tìm thấy bài viết");
    }

    public Task<RatingSummary> RateAsync(long articleId, byte score) =>
        ratings.UpsertAsync(articleId, currentUser.Id, score);
}
