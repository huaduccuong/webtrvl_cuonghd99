using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Extensions.Options;
using TravelSite.Application.Common;

namespace TravelSite.Application.Localization;

public sealed class TranslationOptions
{
    public string? Endpoint { get; set; }
    public string? ApiKey { get; set; }
}

public sealed class LibreTranslateClient(HttpClient http, IOptions<TranslationOptions> options)
{
    private readonly Uri? _endpoint = ReadEndpoint(options.Value.Endpoint);

    public bool IsConfigured => _endpoint is not null;

    public async Task<IReadOnlyList<string>> TranslateAsync(
        string source, string target, IReadOnlyList<string> segments, CancellationToken cancellationToken)
    {
        if (_endpoint is null)
            throw new AppException(503, "Dịch tự động chưa được cấu hình.");

        var output = new List<string>(segments.Count);
        try
        {
            foreach (var batch in segments.Chunk(20))
            {
                var payload = new Dictionary<string, object>
                {
                    ["q"] = batch,
                    ["source"] = ProviderCode(source),
                    ["target"] = ProviderCode(target),
                    ["format"] = "text"
                };
                if (!string.IsNullOrWhiteSpace(options.Value.ApiKey)) payload["api_key"] = options.Value.ApiKey;

                using var response = await http.PostAsJsonAsync(_endpoint, payload, cancellationToken);
                response.EnsureSuccessStatusCode();
                using var json = await JsonDocument.ParseAsync(
                    await response.Content.ReadAsStreamAsync(cancellationToken), cancellationToken: cancellationToken);
                if (!json.RootElement.TryGetProperty("translatedText", out var translated)
                    || translated.ValueKind != JsonValueKind.Array || translated.GetArrayLength() != batch.Length)
                    throw new AppException(502, "Dịch vụ dịch trả về kết quả thiếu hoặc sai định dạng.");

                foreach (var item in translated.EnumerateArray())
                {
                    if (item.ValueKind != JsonValueKind.String || string.IsNullOrWhiteSpace(item.GetString()))
                        throw new AppException(502, "Dịch vụ dịch trả về đoạn văn rỗng.");
                    output.Add(item.GetString()!);
                }
            }
        }
        catch (Exception error) when (error is HttpRequestException or JsonException
            || (error is OperationCanceledException && !cancellationToken.IsCancellationRequested))
        {
            throw new AppException(502, "Không nhận được bản dịch. Hãy kiểm tra kết nối và mô hình ngôn ngữ của dịch vụ.");
        }

        return output;
    }

    private static Uri? ReadEndpoint(string? value) =>
        Uri.TryCreate(value, UriKind.Absolute, out var endpoint)
            && endpoint.Scheme is "https" or "http" && string.IsNullOrEmpty(endpoint.UserInfo) ? endpoint : null;

    private static string ProviderCode(string locale) => locale == "zh-Hans" ? "zh" : locale;
}
