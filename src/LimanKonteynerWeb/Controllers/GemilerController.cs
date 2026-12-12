using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using LimanKonteynerWeb.Data;

namespace LimanKonteynerWeb.Controllers;

public class GemilerController : Controller
{
    private readonly DbHelper _db;

    public GemilerController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index()
    {
        const string sql = @"
            SELECT g.GemiID, g.GemiAdi, g.IMONo, g.Bayrak, g.KapasiteTEU,
                   f.FirmaAdi,
                   COUNT(o.OperasyonID) AS SeferSayisi,
                   MAX(CASE WHEN o.AyrilisZamani IS NULL THEN 1 ELSE 0 END) AS LimandaMi
            FROM Gemiler g
            INNER JOIN Firmalar f ON g.FirmaID = f.FirmaID
            LEFT JOIN Gemi_Operasyonlari o ON g.GemiID = o.GemiID
            GROUP BY g.GemiID, g.GemiAdi, g.IMONo, g.Bayrak, g.KapasiteTEU, f.FirmaAdi
            ORDER BY g.GemiID DESC";

        ViewBag.ArmatorFirmalar = _db.SorguCalistir(
            "SELECT FirmaID, FirmaAdi FROM Firmalar WHERE FirmaTuru = N'Armatör' ORDER BY FirmaAdi");

        var dt = _db.SorguCalistir(sql);
        return View(dt);
    }

    [HttpPost]
    public IActionResult Ekle(string gemiAdi, string imoNo, string? bayrak, int kapasiteTeu, int firmaId)
    {
        try
        {
            const string sql = @"
                INSERT INTO Gemiler (GemiAdi, IMONo, Bayrak, KapasiteTEU, FirmaID)
                VALUES (@Adi, @Imo, @Bayrak, @Kapasite, @FirmaId)";

            _db.KomutCalistir(sql,
                new SqlParameter("@Adi", gemiAdi.Trim()),
                new SqlParameter("@Imo", imoNo.Trim()),
                new SqlParameter("@Bayrak", string.IsNullOrWhiteSpace(bayrak) ? DBNull.Value : bayrak.Trim()),
                new SqlParameter("@Kapasite", kapasiteTeu),
                new SqlParameter("@FirmaId", firmaId));

            TempData["Basari"] = $"'{gemiAdi}' gemisi sisteme eklendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult Sil(int gemiId)
    {
        try
        {
            _db.KomutCalistir("DELETE FROM Gemiler WHERE GemiID = @Id", new SqlParameter("@Id", gemiId));
            TempData["Basari"] = "Gemi kaydı silindi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = "Bu geminin geçmiş veya aktif operasyon kaydı bulunduğu için silinemez. Detay: " + ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }
}
