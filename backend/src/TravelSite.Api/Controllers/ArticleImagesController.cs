using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using SkiaSharp;
using TravelSite.Application.Common;

namespace TravelSite.Api.Controllers;

[ApiController]
[Route("api/v1/article-images")]
public sealed class ArticleImagesController(IWebHostEnvironment environment) : ControllerBase
{
    private const int MaxBytes = 4 * 1024 * 1024;
    private const int MaxFiles = 2000;
    private const long StorageBytes = 512L * 1024 * 1024;
    private string StoragePath => Path.Combine(environment.ContentRootPath, "App_Data", "article-images");

    [HttpPost]
    [Authorize(Policy = Permissions.ArticleManage)]
    [EnableRateLimiting("article-images")]
    [RequestSizeLimit(MaxBytes)]
    public async Task<IActionResult> Upload(CancellationToken cancellationToken)
    {
        if (Request.ContentLength is > MaxBytes)
            return Failure(413, "Ảnh tối đa 4 MB.");
        if (Request.ContentType is not ("image/jpeg" or "image/png" or "image/webp" or "application/octet-stream"))
            return Failure(415, "Chỉ chấp nhận ảnh JPEG, PNG hoặc WebP.");

        Directory.CreateDirectory(StoragePath);
        FileStream storageLock;
        try
        {
            storageLock = System.IO.File.Open(Path.Combine(StoragePath, ".upload.lock"),
                FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None);
        }
        catch (IOException)
        {
            return Failure(429, "Đang xử lý một ảnh khác. Vui lòng thử lại.");
        }

        using (storageLock)
        {
            var stored = new DirectoryInfo(StoragePath).EnumerateFiles("*.webp").Take(MaxFiles).ToArray();
            if (stored.Length >= MaxFiles || stored.Sum(file => file.Length) >= StorageBytes)
                return Failure(507, "Kho ảnh đã đầy.");

            using var input = new MemoryStream();
            using var timeout = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
            timeout.CancelAfter(TimeSpan.FromSeconds(20));
            try
            {
                var buffer = new byte[64 * 1024];
                int read;
                while ((read = await Request.Body.ReadAsync(buffer, timeout.Token)) > 0)
                {
                    if (input.Length + read > MaxBytes) return Failure(413, "Ảnh tối đa 4 MB.");
                    input.Write(buffer, 0, read);
                }
                input.Position = 0;
                using var codec = SKCodec.Create(input);
                if (codec is null || codec.EncodedFormat is not (SKEncodedImageFormat.Jpeg or SKEncodedImageFormat.Png or SKEncodedImageFormat.Webp))
                    return Failure(415, "Chỉ chấp nhận ảnh JPEG, PNG hoặc WebP.");

                var info = codec.Info;
                if ((long)info.Width * info.Height > 16_000_000 || Math.Max(info.Width, info.Height) > 6000)
                    return Failure(413, "Ảnh tối đa 16 megapixel, mỗi cạnh tối đa 6.000 pixel.");

                var decodeInfo = new SKImageInfo(info.Width, info.Height, SKColorType.Rgba8888, SKAlphaType.Premul);
                using var bitmap = new SKBitmap(decodeInfo);
                if (codec.GetPixels(decodeInfo, bitmap.GetPixels()) != SKCodecResult.Success)
                    return Failure(415, "Tệp ảnh bị hỏng hoặc không đọc được.");
                using var resized = ResizeAndOrient(bitmap, codec.EncodedOrigin);
                using var output = resized.Encode(SKEncodedImageFormat.Webp, 82);
                if (output is null) return Failure(415, "Không xử lý được tệp ảnh.");
                if (stored.Sum(file => file.Length) + output.Size > StorageBytes)
                    return Failure(507, "Kho ảnh đã đầy.");

                var id = Guid.NewGuid();
                var temporary = Path.Combine(StoragePath, ".upload.tmp");
                try
                {
                    await System.IO.File.WriteAllBytesAsync(temporary, output.ToArray(), timeout.Token);
                    System.IO.File.Move(temporary, FilePath(id));
                }
                finally
                {
                    if (System.IO.File.Exists(temporary)) System.IO.File.Delete(temporary);
                }
                return Ok(new { url = Url.Action(nameof(Get), new { id }) });
            }
            catch (BadHttpRequestException exception) when (exception.StatusCode == 413)
            {
                return Failure(413, "Ảnh tối đa 4 MB.");
            }
            catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested)
            {
                return Failure(408, "Tải ảnh quá thời gian. Vui lòng thử lại.");
            }
        }
    }

    private static SKBitmap ResizeAndOrient(SKBitmap source, SKEncodedOrigin origin)
    {
        var width = source.Width;
        var height = source.Height;
        var swapped = origin is SKEncodedOrigin.LeftTop or SKEncodedOrigin.RightTop or SKEncodedOrigin.RightBottom or SKEncodedOrigin.LeftBottom;
        var scale = Math.Min(1f, 1600f / Math.Max(width, height));
        var result = new SKBitmap(Math.Max(1, (int)Math.Round((swapped ? height : width) * scale)),
            Math.Max(1, (int)Math.Round((swapped ? width : height) * scale)));
        using var canvas = new SKCanvas(result);
        canvas.Clear(SKColors.Transparent);
        canvas.Scale(scale);
        var matrix = origin switch
        {
            SKEncodedOrigin.TopRight => new SKMatrix(-1, 0, width, 0, 1, 0, 0, 0, 1),
            SKEncodedOrigin.BottomRight => new SKMatrix(-1, 0, width, 0, -1, height, 0, 0, 1),
            SKEncodedOrigin.BottomLeft => new SKMatrix(1, 0, 0, 0, -1, height, 0, 0, 1),
            SKEncodedOrigin.LeftTop => new SKMatrix(0, 1, 0, 1, 0, 0, 0, 0, 1),
            SKEncodedOrigin.RightTop => new SKMatrix(0, -1, height, 1, 0, 0, 0, 0, 1),
            SKEncodedOrigin.RightBottom => new SKMatrix(0, -1, height, -1, 0, width, 0, 0, 1),
            SKEncodedOrigin.LeftBottom => new SKMatrix(0, 1, 0, -1, 0, width, 0, 0, 1),
            _ => SKMatrix.Identity,
        };
        canvas.Concat(matrix);
        using var image = SKImage.FromBitmap(source);
        canvas.DrawImage(image, 0, 0, new SKSamplingOptions(SKFilterMode.Linear, SKMipmapMode.None));
        return result;
    }

    [HttpGet("{id:guid}")]
    public IActionResult Get(Guid id)
    {
        var path = FilePath(id);
        if (!System.IO.File.Exists(path)) return NotFound();
        Response.Headers.CacheControl = "public, max-age=31536000, immutable";
        Response.Headers.XContentTypeOptions = "nosniff";
        return PhysicalFile(path, "image/webp");
    }

    private string FilePath(Guid id) => Path.Combine(StoragePath, $"{id:N}.webp");
    private ObjectResult Failure(int status, string message) => StatusCode(status, new { status, message });
}
