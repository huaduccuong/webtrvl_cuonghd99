using Microsoft.AspNetCore.Mvc;
using TravelSite.Application.Locations;
using TravelSite.Application.Places;
using TravelSite.Data.Models;

namespace TravelSite.Api.Controllers;

/// <summary>Dữ liệu tra cứu công khai: khu vực, địa điểm gần một toạ độ.</summary>
[ApiController]
[Route("api/v1")]
public sealed class LookupController(LocationService locations, PlaceService places) : ControllerBase
{
    [HttpGet("locations")]
    public Task<IReadOnlyList<LocationItem>> Locations() => locations.ListAsync();

    /// <summary>Ví dụ: /api/v1/places/nearby?lat=11.89&amp;lng=108.42&amp;radiusKm=5&amp;type=1</summary>
    [HttpGet("places/nearby")]
    public Task<IReadOnlyList<NearbyPlace>> Nearby(
        [FromQuery] double lat,
        [FromQuery] double lng,
        [FromQuery] double radiusKm = 5,
        [FromQuery] byte? type = null,
        [FromQuery] int top = 20) =>
        places.GetNearbyAsync(lat, lng, radiusKm, type, top);
}
