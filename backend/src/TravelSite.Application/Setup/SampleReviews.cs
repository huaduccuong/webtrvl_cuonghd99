using System.Text.Json;
using TravelSite.Application.Articles;
using TravelSite.Application.Common;
using TravelSite.Data.Repositories;

namespace TravelSite.Application.Setup;

internal static class SampleReviews
{
    private sealed record Sample(string Slug, string Category, string Product, string Title, string Summary,
        string Considerations, ReviewSource[] Sources, bool Featured = false);

    private static readonly Sample[] Items =
    [
        new("review-soundcore-q20i", "cong-nghe", "soundcore Q20i",
            "soundcore Q20i có hợp để nghe khi đi làm?",
            "Một lựa chọn để cân nhắc nếu bạn muốn tai nghe chụp tai có chống ồn và cần chuyển giữa laptop với điện thoại.",
            "Hãng công bố thời lượng tới 40 giờ khi bật chống ồn và hỗ trợ kết nối hai thiết bị Bluetooth. Khi dùng cáp AUX, chế độ chống ồn không hoạt động. Nếu đeo nhiều giờ, hãy dành thời gian thử lực kẹp và độ thoáng của đệm tai.",
            [new("soundcore · Thông số Q20i", "https://www.soundcore.com/products/q20i-a3004z31", "Thời lượng pin công bố, kết nối đa điểm và giới hạn chế độ AUX.")], true),
        new("review-philips-na120", "gia-dung", "Philips Airfryer NA120/00",
            "Philips NA120/00 4,2 lít phù hợp căn bếp nào?",
            "Mẫu nồi một giỏ với núm vặn cơ, đáng xem nếu bạn chủ yếu nấu món ăn kèm theo từng mẻ.",
            "Thông số của Philips cho biết nồi có một giỏ 4,2 lít và điều khiển cơ. Hãy xem kích thước giỏ thực tế nếu bạn thường làm món dài như cá nguyên con. Đo chỗ đặt bao gồm khoảng trống để rút giỏ về phía trước.",
            [
                new("Philips Việt Nam · NA120/00", "https://www.philips.com.vn/c-p/NA120_00/1000-series-airfryer-1000-series-42l", "Dung tích, điều khiển và thông số sản phẩm."),
                new("Philips Việt Nam · Hỗ trợ NA120/00", "https://www.philips.com.vn/c-p/NA120_00/1000-series-airfryer-1000-series-42l/support", "Hướng dẫn sử dụng và thông tin bảo hành.")
            ]),
        new("review-logitech-signature-m650", "cong-nghe", "Logitech Signature M650",
            "Chọn Logitech M650 hay M650 L?",
            "Cỡ tay và hướng cầm là hai điểm cần kiểm tra trước khi chọn phiên bản chuột Signature M650.",
            "Logitech hướng M650 tới tay nhỏ hoặc trung bình và M650 L tới tay lớn. Dòng này có cả biến thể dành cho người thuận tay trái. Hãy kiểm tra chính xác phiên bản trong tên sản phẩm và hình ảnh của shop trước khi đặt.",
            [new("Logitech Việt Nam · Signature M650", "https://www.logitech.com/vi-vn/shop/p/m650-signature-wireless-mouse.910-006263", "Thông tin về kích cỡ và phiên bản cho người thuận tay trái.")])
    ];

    internal static async Task SeedAsync(ArticleRepository articles, long authorId)
    {
        var categories = (await articles.ListCategoriesAsync()).Where(c => c.IsReviewCategory).ToDictionary(c => c.Slug);
        foreach (var sample in Items)
        {
            if (!categories.TryGetValue(sample.Category, out var category)
                || await articles.GetBySlugAsync(sample.Slug, includeDraft: true, countView: false) is not null)
                continue;

            var saved = await articles.SaveAsync(new ArticleSaveParams
            {
                Slug = sample.Slug,
                Title = sample.Title,
                TitleUnaccent = TextHelper.RemoveDiacritics(sample.Title),
                Summary = sample.Summary,
                ContentJson = JsonSerializer.Serialize(new[]
                {
                    new { type = "paragraph", text = "Bài mẫu biên tập từ nguồn của nhà sản xuất. Nhận định mua hàng dựa trên thông số và nhu cầu sử dụng." },
                    new { type = "heading", text = "Điểm cần cân nhắc" },
                    new { type = "paragraph", text = sample.Considerations }
                }),
                ReviewJson = new ProductReview(sample.Product, sample.Sources, []).ToStorageJson(),
                CategoryId = category.Id,
                IsFeatured = sample.Featured,
                EditorId = authorId,
                ChangeNote = "Tạo bài review minh họa"
            });

            await articles.SetStatusAsync(saved.Id, 1, authorId, saved.RowVer);
        }
    }
}
