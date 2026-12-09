using System.Data;
using Dapper;
using TravelSite.Data.Models;

namespace TravelSite.Data.Repositories;

public sealed class PlaceRepository(DbConnectionFactory db)
{
    public async Task<IReadOnlyList<NearbyPlace>> GetNearbyAsync(double lat, double lng, double radiusKm, byte? type, int top)
    {
        using var conn = db.Create();
        var rows = await conn.QueryAsync<NearbyPlace>("dbo.usp_Place_GetNearby",
            new { Lat = lat, Lng = lng, RadiusKm = radiusKm, Type = type, Top = top },
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }
}
