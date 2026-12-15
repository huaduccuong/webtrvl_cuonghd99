namespace TravelSite.Application.Setup;

internal sealed record SampleStory(
    string Slug, string Title, string Category, string Location, string Image,
    string Summary, string Opening, string Suggestion, bool Featured = false);

internal static class SampleStories
{
    internal static readonly SampleStory[] Items =
    [
        new("ca-phe-sang-da-lat", "Một buổi sáng giữa rừng thông Đà Lạt", "o-dau", "da-lat", "da-lat",
            "Những chốn nghỉ chân trên cao nguyên dành cho người muốn thức dậy giữa sương và mùi thông.",
            "Rời trung tâm từ sớm, phố dốc dần nhường chỗ cho những khoảng rừng thông và thung lũng nhà kính. Khi sương tan, ánh sáng rọi qua từng hàng cây và làm lộ những con đường đất nhỏ.",
            "Chọn chỗ ở gần tuyến đường mình định đi, hỏi chủ nhà về đường vào khi trời mưa và dành thời gian đi bộ quanh nơi lưu trú."),
        new("mot-bat-pho-ha-noi", "Hà Nội trong một bát phở buổi sớm", "am-thuc", "ha-noi", "ha-noi",
            "Từ mùi nước dùng đến nhịp những hàng quán đầu ngày, một cách rất Hà Nội để bắt đầu buổi sáng.",
            "Buổi sáng trong phố cũ bắt đầu bằng tiếng xe đạp, tiếng mở cửa và mùi hành thơm từ những nồi nước dùng. Người ghé quán thường ăn nhanh, rồi lại nhập vào dòng người trên phố.",
            "Hãy dành thời gian đi bộ qua vài con phố vào sáng sớm. Thử nếm nước dùng trước khi thêm gia vị và hỏi quán về những phần thịt có trong ngày."),
        new("phu-quoc-lich-trinh", "Phú Quốc cho một cuối tuần bên biển", "cam-nang", "phu-quoc", "phu-quoc",
            "Lịch trình thong thả qua những bãi biển, làng chài và một buổi chiều ngắm hoàng hôn.",
            "Một cuối tuần trên đảo vừa đủ để đi dọc một phần bờ biển, ghé một làng chài và dành vài giờ chỉ để ngồi nhìn nước đổi màu.",
            "Gom các điểm dừng theo từng phần của đảo để đỡ di chuyển. Kiểm tra dự báo sóng gió trước khi đặt hoạt động trên biển và dành một khoảng thời gian dự phòng cho ngày mưa."),
        new("ha-giang-mua-nui-xanh", "Theo những khúc cua qua miền đá Hà Giang", "trai-nghiem", "ha-giang", "ha-giang",
            "Một hành trình qua sườn núi đá vôi, những thung lũng nhỏ và các con đường gấp khúc.",
            "Đường núi đổi cảnh sau mỗi khúc cua. Có đoạn nhìn xuống ruộng ngô và mái nhà nhỏ, có đoạn chỉ thấy những vách đá sáng lên khi mây tách ra.",
            "Chia hành trình thành những chặng ngắn, chọn điểm dừng an toàn để ngắm cảnh và tránh đi đường đèo khi tầm nhìn kém."),
        new("hoi-an-khi-thanh-pho-len-den", "Hội An, khi phố cổ lên đèn", "diem-den", "hoi-an", "hoi-an",
            "Dọc đôi bờ sông Hoài, một Hội An khác hiện ra khi ánh chiều nhường chỗ cho những chiếc đèn lồng.",
            "Khi mặt trời thấp dần, những bức tường vàng dịu lại. Người đi bộ tụ về ven sông, rồi tản vào các con hẻm khi những chiếc đèn lồng bắt đầu sáng.",
            "Đi bộ qua phố vào cuối chiều, ghé một quán nhỏ ở khu yên tĩnh rồi quay lại ven sông sau khi trời tối.", true),
        new("ninh-binh-nhung-ngay-cham", "Ninh Bình, nơi thời gian trôi chậm lại", "diem-den", "ninh-binh", "ninh-binh",
            "Len theo dòng nước xanh của Tràng An, qua những dãy núi đá vôi và một miền quê vẫn giữ được nhịp sống khoan thai.",
            "Từ bến thuyền, dòng nước dẫn qua từng vạt núi đá vôi. Trong những đoạn lòng sông hẹp, tiếng mái chèo vọng vào vách đá trước khi cảnh vật lại mở ra thành thung lũng.",
            "Đến bến vào buổi sáng nếu muốn có thêm thời gian đi bộ quanh khu vực. Dành ít nhất nửa ngày cho chuyến thuyền và chọn tuyến phù hợp với những điểm muốn ghé.", true)
    ];
}
