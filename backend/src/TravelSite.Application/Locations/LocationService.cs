using TravelSite.Data.Models;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Locations;

public sealed class LocationService(LocationRepository locations)
{
    public Task<IReadOnlyList<LocationItem>> ListAsync() => locations.ListAsync();
}
