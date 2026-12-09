using TravelSite.Application.Common;
using TravelSite.Data.Models;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Places;

public sealed class PlaceService(PlaceRepository places)
{
    public Task<IReadOnlyList<NearbyPlace>> GetNearbyAsync(double lat, double lng, double radiusKm, byte? type, int top)
    {
        if (lat is < -90 or > 90 || lng is < -180 or > 180)
            throw AppException.BadRequest("Toạ độ không hợp lệ");

        return places.GetNearbyAsync(lat, lng, radiusKm, type, top);
    }
}
