namespace TravelSite.Application.Setup;

internal sealed record SampleTranslation(string Slug, string Language, string Title, string Summary,
    string Opening, string Heading, string Suggestion, string Tip);

internal static class SampleTranslations
{
    private const string NinhBinh = "ninh-binh-nhung-ngay-cham";
    private const string EnglishHeading = "Planning your visit";
    private const string EnglishTip = "Check local opening hours and the weather before you set out.";

    internal static readonly SampleTranslation[] Items =
    [
        new(NinhBinh, "en", "Ninh Binh, where time slows down",
            "Follow the green waters of Trang An through limestone mountains and a countryside that keeps its own gentle pace.",
            "From the boat landing, the water leads between folds of limestone. In narrow stretches, the sound of the paddle echoes off the rock before the scenery opens into another valley.",
            EnglishHeading, "Arrive at the landing in the morning if you want time for a walk nearby. Allow at least half a day for the boat trip and choose the route that passes the places you want to see.", EnglishTip),
        new(NinhBinh, "ja", "時間がゆっくり流れるニンビン",
            "チャンアンの緑の水路をたどり、石灰岩の山々とのどかな田園地帯を巡ります。",
            "船着き場から、水路は石灰岩の山々の間を縫って続きます。川幅の狭いところでは櫂の音が岩壁に響き、その先に谷が開けます。",
            "旅のヒント", "周辺を散策したいなら、朝のうちに船着き場へ。船旅には少なくとも半日を見込み、行きたい場所を通るルートを選びましょう。",
            "出発前に現地の営業時間と天気を確認しましょう。"),
        new(NinhBinh, "ko", "시간이 천천히 흐르는 닌빈",
            "짱안의 푸른 물길을 따라 석회암 산과 여유로운 시골 풍경 사이를 지나갑니다.",
            "선착장에서 출발한 물길은 석회암 산 사이로 이어집니다. 좁은 구간에서는 노 젓는 소리가 바위에 울려 퍼지고, 이내 시야가 넓은 골짜기로 열립니다.",
            "여행 팁", "주변을 걸어 보고 싶다면 오전에 선착장에 도착하세요. 뱃길 여행에는 적어도 반나절을 잡고, 보고 싶은 곳을 지나는 코스를 고르세요.",
            "출발 전에 현지 운영 시간과 날씨를 확인하세요."),
        new(NinhBinh, "zh-Hans", "宁平，时间慢下来的地方",
            "沿着长安的碧绿水道，穿过石灰岩群山，走进依然从容的乡间。",
            "从码头出发，水道蜿蜒于石灰岩山峦之间。河道狭窄处，划桨声在岩壁间回响，随后眼前又豁然展开一片山谷。",
            "出行建议", "想在附近散步的话，可以上午抵达码头。乘船游览至少预留半天，再选择经过心仪景点的路线。",
            "出发前请查询当地的开放时间和天气。"),
        new(NinhBinh, "th", "นิงห์บิ่ญ ที่ซึ่งเวลาเดินช้าลง",
            "ล่องไปตามสายน้ำสีเขียวของจ่างอาน ผ่านภูเขาหินปูนและชนบทที่ยังคงจังหวะชีวิตอันเนิบช้า",
            "จากท่าเรือ สายน้ำคดเคี้ยวผ่านภูเขาหินปูน ช่วงที่ทางน้ำแคบ เสียงพายสะท้อนกับหน้าผา ก่อนทิวทัศน์จะเปิดกว้างเป็นหุบเขาอีกครั้ง",
            "แนะนำการเดินทาง", "หากอยากเดินเล่นรอบบริเวณ ควรมาถึงท่าเรือตอนเช้า เผื่อเวลาอย่างน้อยครึ่งวันสำหรับการล่องเรือและเลือกเส้นทางที่ผ่านจุดที่อยากชม",
            "ตรวจสอบเวลาเปิดทำการและสภาพอากาศในพื้นที่ก่อนออกเดินทาง"),
        new("hoi-an-khi-thanh-pho-len-den", "en", "Hoi An, when the old town lights up",
            "Along the Hoai River, a different Hoi An appears as fading daylight gives way to lanterns.",
            "As the sun sinks, the yellow walls soften in color. Pedestrians gather by the water, then disappear into the lanes as the lanterns light up.",
            EnglishHeading, "Walk through the old town in late afternoon, stop at a small café on a quiet street and return to the river after dark.", EnglishTip),
        new("ha-giang-mua-nui-xanh", "en", "Following the bends through Ha Giang’s rocky highlands",
            "A journey past limestone slopes, small valleys and winding mountain roads.",
            "The scene changes at each bend. One moment you look down on cornfields and small roofs. The next, shafts of light find the cliffs as the clouds part.",
            EnglishHeading, "Break the drive into short stretches, choose safe viewpoints and stay off mountain passes when visibility is poor.", EnglishTip),
        new("phu-quoc-lich-trinh", "en", "A weekend by the sea on Phu Quoc",
            "An unhurried itinerary with beaches, a fishing village and an afternoon sunset.",
            "A weekend on the island is enough to explore part of the coast, stop in a fishing village and spend a few hours watching the water change color.",
            EnglishHeading, "Group stops by area to cut down on travel. Check the wind and waves before booking activities at sea and leave some time free for rain.", EnglishTip),
        new("mot-bat-pho-ha-noi", "en", "Hanoi in a bowl of morning pho",
            "From fragrant broth to the pace of an early street stall, breakfast is a way to meet the city.",
            "A morning in the old streets begins with bicycles, opening doors and the smell of scallions above simmering stockpots. Diners finish breakfast and fold back into the flow of the street.",
            EnglishHeading, "Take an early walk through a few streets. Taste the broth before adding condiments and ask the stall what cuts of meat it is serving that day.", EnglishTip),
        new("ca-phe-sang-da-lat", "en", "A morning among the pines of Da Lat",
            "Highland stays for travelers who want to wake to mist and the scent of pine.",
            "Leave the center early and steep streets give way to stands of pines and valleys of greenhouses. As the fog lifts, the light picks out narrow dirt paths between the trees.",
            EnglishHeading, "Stay close to the route you plan to follow, ask your host about access after rain and give yourself time to walk around the property.", EnglishTip)
    ];
}
