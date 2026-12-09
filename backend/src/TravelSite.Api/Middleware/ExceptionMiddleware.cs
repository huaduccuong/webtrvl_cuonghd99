using Microsoft.Data.SqlClient;
using TravelSite.Api.Contracts;
using TravelSite.Application.Common;

namespace TravelSite.Api.Middleware;

/// <summary>
/// Bắt mọi lỗi và trả JSON thống nhất { status, message }.
/// Stored procedure báo lỗi nghiệp vụ bằng THROW 50xxx, với xxx là mã HTTP:
/// 50400 -> 400, 50401 -> 401, 50403 -> 403, 50404 -> 404, 50409 -> 409.
/// </summary>
public sealed class ExceptionMiddleware(RequestDelegate next, ILogger<ExceptionMiddleware> logger)
{
    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await next(context);
        }
        catch (AppException ex)
        {
            await WriteAsync(context, ex.StatusCode, ex.Message);
        }
        catch (SqlException ex) when (ex.Number is >= 50400 and <= 50599)
        {
            await WriteAsync(context, ex.Number - 50000, ex.Message);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Lỗi không mong muốn khi xử lý {Method} {Path}", context.Request.Method, context.Request.Path);
            await WriteAsync(context, StatusCodes.Status500InternalServerError, "Có lỗi xảy ra, vui lòng thử lại sau");
        }
    }

    private static async Task WriteAsync(HttpContext context, int status, string message)
    {
        if (context.Response.HasStarted) return;

        context.Response.StatusCode = status;
        await context.Response.WriteAsJsonAsync(new ErrorResponse(status, message));
    }
}
