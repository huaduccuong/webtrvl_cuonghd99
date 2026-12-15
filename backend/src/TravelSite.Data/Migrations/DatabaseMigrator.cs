using System.Text.RegularExpressions;
using Dapper;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace TravelSite.Data.Migrations;

/// <summary>
/// Tự dựng database khi API khởi động, đọc script trong thư mục "database" cạnh file chạy:
///   1. Tạo database nếu chưa có.
///   2. migrations/*.sql: mỗi file chạy MỘT lần, lưu tên vào dbo.SchemaVersions.
///   3. procedures/**/*.sql: chạy lại mỗi lần (CREATE OR ALTER), luôn khớp code mới nhất.
///   4. seed/*.sql: chạy lại mỗi lần, script tự kiểm tra để không thêm trùng.
/// Script được tách theo dòng "GO" giống SSMS.
/// </summary>
public sealed partial class DatabaseMigrator(IOptions<DatabaseOptions> options, ILogger<DatabaseMigrator> logger)
{
    private readonly string _connectionString = options.Value.ConnectionString;

    [GeneratedRegex(@"^\s*GO\s*(?:--.*)?$", RegexOptions.Multiline | RegexOptions.IgnoreCase)]
    private static partial Regex GoSeparator();

    [GeneratedRegex("^[A-Za-z0-9_]+$")]
    private static partial Regex SafeDatabaseName();

    public async Task MigrateAsync(CancellationToken ct = default)
    {
        var scriptsRoot = Path.Combine(AppContext.BaseDirectory, "database");
        if (!Directory.Exists(scriptsRoot))
            throw new DirectoryNotFoundException($"Không thấy thư mục script: {scriptsRoot}");

        if (options.Value.CreateIfMissing)
            await EnsureDatabaseAsync(ct);

        await using var conn = new SqlConnection(_connectionString);
        await conn.OpenAsync(ct);

        await conn.ExecuteAsync("""
            IF OBJECT_ID(N'dbo.SchemaVersions', N'U') IS NULL
                CREATE TABLE dbo.SchemaVersions (
                    ScriptName NVARCHAR(255) NOT NULL CONSTRAINT PK_SchemaVersions PRIMARY KEY,
                    AppliedAt  DATETIME2(3)  NOT NULL CONSTRAINT DF_SchemaVersions_AppliedAt DEFAULT (SYSUTCDATETIME())
                );
            """);

        var applied = (await conn.QueryAsync<string>("SELECT ScriptName FROM dbo.SchemaVersions"))
            .ToHashSet(StringComparer.OrdinalIgnoreCase);

        // 2. Migrations: chạy một lần, trong transaction
        foreach (var file in GetScripts(scriptsRoot, "migrations"))
        {
            var name = RelativeName(scriptsRoot, file);
            if (applied.Contains(name)) continue;

            logger.LogInformation("Chạy migration {Script}", name);
            using var tx = conn.BeginTransaction();
            await ExecuteScriptAsync(conn, tx, await File.ReadAllTextAsync(file, ct), ct);
            await conn.ExecuteAsync("INSERT dbo.SchemaVersions (ScriptName) VALUES (@name)", new { name }, tx);
            tx.Commit();
        }

        // 3. Stored procedures
        foreach (var file in GetScripts(scriptsRoot, "procedures"))
            await ExecuteScriptAsync(conn, null, await File.ReadAllTextAsync(file, ct), ct);

        // 4. Seed
        foreach (var file in GetScripts(scriptsRoot, "seed"))
            await ExecuteScriptAsync(conn, null, await File.ReadAllTextAsync(file, ct), ct);

        logger.LogInformation("Database đã sẵn sàng");
    }

    /// <summary>Kết nối vào master và tạo database nếu chưa có. Thử lại vì SQL Server trong Docker có thể chưa khởi động xong.</summary>
    private async Task EnsureDatabaseAsync(CancellationToken ct)
    {
        var builder = new SqlConnectionStringBuilder(_connectionString);
        var dbName = builder.InitialCatalog;

        if (string.IsNullOrWhiteSpace(dbName) || !SafeDatabaseName().IsMatch(dbName))
            throw new InvalidOperationException("Tên database trong chuỗi kết nối chỉ được gồm chữ, số và dấu gạch dưới.");

        builder.InitialCatalog = "master";

        for (var attempt = 1; ; attempt++)
        {
            try
            {
                await using var conn = new SqlConnection(builder.ConnectionString);
                await conn.OpenAsync(ct);
                await conn.ExecuteAsync($"IF DB_ID(N'{dbName}') IS NULL CREATE DATABASE [{dbName}];");
                return;
            }
            catch (SqlException ex) when (attempt < 10)
            {
                logger.LogWarning("Chưa kết nối được SQL Server (lần {Attempt}): {Message}. Thử lại sau 3 giây...", attempt, ex.Message);
                await Task.Delay(TimeSpan.FromSeconds(3), ct);
            }
        }
    }

    private static async Task ExecuteScriptAsync(SqlConnection conn, SqlTransaction? tx, string script, CancellationToken ct)
    {
        foreach (var batch in GoSeparator().Split(script))
        {
            if (string.IsNullOrWhiteSpace(batch)) continue;

            await using var cmd = new SqlCommand(batch, conn, tx) { CommandTimeout = 120 };
            await cmd.ExecuteNonQueryAsync(ct);
        }
    }

    private static IEnumerable<string> GetScripts(string root, string folder)
    {
        var dir = Path.Combine(root, folder);
        if (!Directory.Exists(dir)) return [];

        return Directory.EnumerateFiles(dir, "*.sql", SearchOption.AllDirectories)
            .OrderBy(f => RelativeName(root, f), StringComparer.Ordinal);
    }

    private static string RelativeName(string root, string file) =>
        Path.GetRelativePath(root, file).Replace('\\', '/');
}
