using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using LimanKonteynerWeb.Data;

namespace LimanKonteynerWeb.Controllers;

public class KonteynerlerController : Controller
{
    private readonly DbHelper _db;

    public KonteynerlerController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index(string? durum, string? tip, string? ara)
    {
        const string sql = @"
            SELECT k.KonteynerID, k.KonteynerNo, k.Tip, k.Agirlik, k.Durum,
                   f.FirmaAdi, b.BlokKodu,
                   dbo.fn_SahadaBeklemeGunu(k.KonteynerID) AS BeklemeGunu,
                   (SELECT COUNT(*) FROM Konteyner_Hareketleri h WHERE h.KonteynerID = k.KonteynerID) AS HareketSayisi
            FROM Konteynerler k
            INNER JOIN Firmalar f ON k.FirmaID = f.FirmaID
            LEFT JOIN Saha_Bloklari b ON k.BlokID = b.BlokID
            WHERE (@Durum IS NULL OR @Durum = '' OR k.Durum = @Durum)
              AND (@Tip IS NULL OR @Tip = '' OR k.Tip = @Tip)
              AND (@Ara IS NULL OR @Ara = '' OR k.KonteynerNo LIKE '%' + @Ara + '%' OR f.FirmaAdi LIKE '%' + @Ara + '%')
            ORDER BY k.KonteynerID DESC";

        var dt = _db.SorguCalistir(sql,
            new SqlParameter("@Durum", (object?)durum ?? DBNull.Value),
            new SqlParameter("@Tip", (object?)tip ?? DBNull.Value),
            new SqlParameter("@Ara", (object?)ara?.Trim() ?? DBNull.Value));

        ViewBag.Firmalar = _db.SorguCalistir("SELECT FirmaID, FirmaAdi FROM Firmalar ORDER BY FirmaAdi");
        ViewBag.SeciliDurum = durum;
        ViewBag.SeciliTip = tip;
        ViewBag.Arama = ara;

        return View(dt);
    }

    // Yeni konteyner kaydi (Gemide bekleyen konteyner olarak sisteme tanimlanir)
    [HttpPost]
    public IActionResult Ekle(string konteynerNo, string tip, decimal agirlik, int firmaId)
    {
        try
        {
            const string sql = @"
                INSERT INTO Konteynerler (KonteynerNo, Tip, Agirlik, FirmaID, BlokID, Durum)
                VALUES (@No, @Tip, @Agirlik, @FirmaId, NULL, N'Gemide')";

            _db.KomutCalistir(sql,
                new SqlParameter("@No", konteynerNo.Trim().ToUpperInvariant()),
                new SqlParameter("@Tip", tip),
                new SqlParameter("@Agirlik", agirlik),
                new SqlParameter("@FirmaId", firmaId));

            TempData["Basari"] = $"'{konteynerNo.ToUpperInvariant()}' konteyneri 'Gemide' durumunda eklendi. Operasyon ekranından tahliye edebilirsiniz.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    // Hareket kaydi olmayan konteyner silindiginde trg_Konteyner_SilmeLog otomatik calisir
    [HttpPost]
    public IActionResult Sil(int konteynerId)
    {
        try
        {
            _db.KomutCalistir("DELETE FROM Konteynerler WHERE KonteynerID = @Id",
                new SqlParameter("@Id", konteynerId));

            TempData["Basari"] = "Konteyner silindi ve trg_Konteyner_SilmeLog trigger'ı tarafından silme log tablosuna kaydedildi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = "Hareket geçmişi bulunan konteyner silinemez (Foreign Key & Hareket Koruma). Detay: " + ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    // sp_KonteynerGecmisi Stored Procedure cagirisi
    public IActionResult Gecmis(string? no)
    {
        ViewBag.KonteynerNo = no?.Trim().ToUpperInvariant();

        if (string.IsNullOrWhiteSpace(no))
        {
            return View(null);
        }

        var temizNo = no.Trim().ToUpperInvariant();
        ViewBag.KonteynerBilgi = _db.SorguCalistir(@"
            SELECT k.KonteynerID, k.KonteynerNo, k.Tip, k.Agirlik, k.Durum, f.FirmaAdi, b.BlokKodu,
                   dbo.fn_SahadaBeklemeGunu(k.KonteynerID) AS BeklemeGunu
            FROM Konteynerler k
            INNER JOIN Firmalar f ON k.FirmaID = f.FirmaID
            LEFT JOIN Saha_Bloklari b ON k.BlokID = b.BlokID
            WHERE k.KonteynerNo = @No",
            new SqlParameter("@No", temizNo));

        var gecmisDt = _db.ProsedurTabloGetir("sp_KonteynerGecmisi",
            new SqlParameter("@KonteynerNo", temizNo));

        return View(gecmisDt);
    }
}
