using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;

namespace TravelSite.Data;

/// <summary>Tạo kết nối SQL Server. Dapper tự mở và đóng kết nối khi gọi procedure.</summary>
public sealed class DbConnectionFactory(IOptions<DatabaseOptions> options)
{
    private readonly string _connectionString = options.Value.ConnectionString;

    public SqlConnection Create() => new(_connectionString);
}
