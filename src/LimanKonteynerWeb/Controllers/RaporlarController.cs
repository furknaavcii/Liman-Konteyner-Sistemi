using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using LimanKonteynerWeb.Data;

namespace LimanKonteynerWeb.Controllers;

public class RaporlarController : Controller
{
    private readonly DbHelper _db;

    public RaporlarController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index(int? firmaId)
    {
        var firmalar = _db.SorguCalistir("SELECT FirmaID, FirmaAdi FROM Firmalar ORDER BY FirmaAdi");
        ViewBag.Firmalar = firmalar;

        var seciliFirma = firmaId ?? (firmalar.Rows.Count > 0 ? Convert.ToInt32(firmalar.Rows[0]["FirmaID"]) : 1);
        ViewBag.SeciliFirmaId = seciliFirma;

        // Tablo degerli fonksiyon dbo.fn_FirmaKonteynerleri kullanimi
        ViewBag.FirmaKonteynerleri = _db.SorguCalistir(
            "SELECT * FROM dbo.fn_FirmaKonteynerleri(@FirmaID)",
            new SqlParameter("@FirmaID", seciliFirma));

        // Personel performans raporu (GROUP BY)
        ViewBag.PersonelPerformans = _db.SorguCalistir(@"
            SELECT TOP 12 p.Ad + ' ' + p.Soyad AS Personel, p.Gorev, p.Vardiya,
                   COUNT(h.HareketID) AS IslemSayisi
            FROM Personeller p
            LEFT JOIN Konteyner_Hareketleri h ON p.PersonelID = h.PersonelID
            GROUP BY p.Ad, p.Soyad, p.Gorev, p.Vardiya
            ORDER BY IslemSayisi DESC");

        // Vinc kullanim raporu
        ViewBag.VincKullanim = _db.SorguCalistir(@"
            SELECT v.VincAdi, v.VincTipi, v.Durum, COUNT(h.HareketID) AS KullanimSayisi
            FROM Vincler v
            LEFT JOIN Konteyner_Hareketleri h ON v.VincID = h.VincID
            GROUP BY v.VincAdi, v.VincTipi, v.Durum
            ORDER BY KullanimSayisi DESC");

        // Konteyner tiplerine gore agirlik istatistikleri
        ViewBag.TipIstatistik = _db.SorguCalistir(@"
            SELECT Tip, COUNT(*) AS Adet,
                   CAST(AVG(Agirlik) AS DECIMAL(10,2)) AS OrtalamaAgirlik,
                   MAX(Agirlik) AS EnAgir
            FROM Konteynerler
            GROUP BY Tip
            ORDER BY Adet DESC");

        // trg_Konteyner_SilmeLog denetim kayitlari
        ViewBag.SilmeLoglari = _db.SorguCalistir(
            "SELECT * FROM Konteyner_Silme_Log ORDER BY SilinmeTarihi DESC");

        return View();
    }

    // trg_Hareket_Koruma INSTEAD OF DELETE trigger'ini canli gostermek icin
    [HttpPost]
    public IActionResult HareketSilmeTesti()
    {
        try
        {
            _db.KomutCalistir("DELETE TOP (1) FROM Konteyner_Hareketleri");
            TempData["Basari"] = "Hareket kaydı silindi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = "trg_Hareket_Koruma Trigger Engeli: " + ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }
}
