using System.Text.Json;
using System.Text.Json.Serialization;

namespace TravelSite.Api.Infrastructure;

/// <summary>
/// Database lưu giờ UTC nhưng SQL Server trả DateTime không kèm múi giờ.
/// Converter này ghi thêm "Z" để trình duyệt hiểu đúng là giờ UTC và tự đổi sang giờ Việt Nam.
/// </summary>
public sealed class UtcDateTimeConverter : JsonConverter<DateTime>
{
    public override DateTime Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options) =>
        reader.GetDateTime().ToUniversalTime();

    public override void Write(Utf8JsonWriter writer, DateTime value, JsonSerializerOptions options) =>
        writer.WriteStringValue(value.Kind == DateTimeKind.Unspecified
            ? DateTime.SpecifyKind(value, DateTimeKind.Utc)
            : value.ToUniversalTime());
}
