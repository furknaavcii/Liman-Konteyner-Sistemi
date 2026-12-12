using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using LimanKonteynerWeb.Data;

namespace LimanKonteynerWeb.Controllers;

public class GemiOperasyonlariController : Controller
{
    private readonly DbHelper _db;

    public GemiOperasyonlariController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index()
    {
        // Dropdown'larda tum gemi ve rihtimlari (durumlariyla) gosteriyoruz ki
        // istenirse dolu rihtim secilip SP / Trigger hata yakalamasi da canli test edilebilsin.
        ViewBag.Gemiler = _db.SorguCalistir(@"
            SELECT g.GemiID, g.GemiAdi, g.IMONo,
                   CASE WHEN EXISTS (SELECT 1 FROM Gemi_Operasyonlari o WHERE o.GemiID = g.GemiID AND o.AyrilisZamani IS NULL)
                        THEN N'Limanda' ELSE N'Denizde' END AS Konum
            FROM Gemiler g
            ORDER BY g.GemiAdi");

        ViewBag.Rihtimlar = _db.SorguCalistir("SELECT RihtimID, RihtimAdi, Durum, UzunlukMetre FROM Rihtimlar ORDER BY RihtimID");

        ViewBag.AktifOperasyonlar = _db.SorguCalistir("SELECT * FROM vw_AktifGemiOperasyonlari ORDER BY OperasyonID DESC");

        ViewBag.GecmisOperasyonlar = _db.SorguCalistir(@"
            SELECT o.OperasyonID, g.GemiAdi, r.RihtimAdi, o.YanasmaZamani, o.AyrilisZamani,
                   DATEDIFF(HOUR, o.YanasmaZamani, o.AyrilisZamani) AS SureSaat,
                   SUM(CASE WHEN h.IslemTuru = N'Tahliye' THEN 1 ELSE 0 END) AS TahliyeSayisi,
                   SUM(CASE WHEN h.IslemTuru = N'Yükleme' THEN 1 ELSE 0 END) AS YuklemeSayisi
            FROM Gemi_Operasyonlari o
            INNER JOIN Gemiler g ON o.GemiID = g.GemiID
            INNER JOIN Rihtimlar r ON o.RihtimID = r.RihtimID
            LEFT JOIN Konteyner_Hareketleri h ON o.OperasyonID = h.OperasyonID
            WHERE o.AyrilisZamani IS NOT NULL
            GROUP BY o.OperasyonID, g.GemiAdi, r.RihtimAdi, o.YanasmaZamani, o.AyrilisZamani
            ORDER BY o.AyrilisZamani DESC");

        return View();
    }

    [HttpPost]
    public IActionResult Yanastir(int gemiId, int rihtimId)
    {
        try
        {
            _db.ProsedurCalistir("sp_GemiYanastir",
                new SqlParameter("@GemiID", gemiId),
                new SqlParameter("@RihtimID", rihtimId));

            TempData["Basari"] = "sp_GemiYanastir çalıştırıldı. Gemi rıhtıma yanaştı ve trg_Operasyon_RihtimDurum trigger'ı rıhtımı 'Dolu' olarak güncelledi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult Ayrilis(int operasyonId)
    {
        try
        {
            _db.ProsedurCalistir("sp_GemiAyrilis",
                new SqlParameter("@OperasyonID", operasyonId));

            TempData["Basari"] = $"Operasyon #{operasyonId} tamamlandı (sp_GemiAyrilis). Rıhtım durumu trigger ile 'Müsait' yapıldı.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }
}
