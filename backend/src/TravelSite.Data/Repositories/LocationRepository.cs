using System.Data;
using Dapper;
using TravelSite.Data.Models;

namespace TravelSite.Data.Repositories;

public sealed class LocationRepository(DbConnectionFactory db)
{
    public async Task<IReadOnlyList<LocationItem>> ListAsync()
    {
        using var conn = db.Create();
        var rows = await conn.QueryAsync<LocationItem>("dbo.usp_Location_List",
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }
}
