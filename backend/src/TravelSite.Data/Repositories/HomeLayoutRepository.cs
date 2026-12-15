using System.Data;
using Dapper;

namespace TravelSite.Data.Repositories;

public sealed record HomeLayoutRow(string SectionsJson, int Revision);

public sealed class HomeLayoutRepository(DbConnectionFactory db)
{
    public async Task<HomeLayoutRow> GetAsync()
    {
        using var connection = db.Create();
        return await connection.QuerySingleAsync<HomeLayoutRow>("dbo.usp_HomeLayout_Get", commandType: CommandType.StoredProcedure);
    }

    public async Task<HomeLayoutRow> SaveAsync(string sectionsJson, int revision)
    {
        using var connection = db.Create();
        return await connection.QuerySingleAsync<HomeLayoutRow>("dbo.usp_HomeLayout_Save",
            new { SectionsJson = sectionsJson, Revision = revision }, commandType: CommandType.StoredProcedure);
    }
}
