namespace TravelSite.Data;

public sealed class DatabaseOptions
{
    /// <summary>Chuỗi kết nối, đọc từ ConnectionStrings:Default.</summary>
    public string ConnectionString { get; set; } = "";

    /// <summary>Tự tạo database, chạy migration, procedure và seed khi API khởi động.</summary>
    public bool AutoMigrate { get; set; } = true;

    /// <summary>Cho phép tạo database qua master. Tắt khi database được tạo trong Control Panel của host.</summary>
    public bool CreateIfMissing { get; set; } = true;
}
