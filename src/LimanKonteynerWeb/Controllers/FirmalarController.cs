using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using LimanKonteynerWeb.Data;

namespace LimanKonteynerWeb.Controllers;

public class FirmalarController : Controller
{
    private readonly DbHelper _db;

    public FirmalarController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index(string? tur)
    {
        var sql = @"
            SELECT f.FirmaID, f.FirmaAdi, f.FirmaTuru, f.VergiNo, f.Telefon, f.Ulke,
                   oz.ToplamKonteyner, oz.Sahada, oz.Gemide, oz.CikisYapan
            FROM Firmalar f
            INNER JOIN vw_FirmaKonteynerOzet oz ON f.FirmaID = oz.FirmaID
            WHERE (@Tur IS NULL OR @Tur = '' OR f.FirmaTuru = @Tur)
            ORDER BY f.FirmaID DESC";

        var dt = _db.SorguCalistir(sql, new SqlParameter("@Tur", (object?)tur ?? DBNull.Value));
        ViewBag.SeciliTur = tur;
        return View(dt);
    }

    [HttpPost]
    public IActionResult Ekle(string firmaAdi, string firmaTuru, string vergiNo, string? telefon, string? ulke)
    {
        try
        {
            const string sql = @"
                INSERT INTO Firmalar (FirmaAdi, FirmaTuru, VergiNo, Telefon, Ulke)
                VALUES (@Adi, @Turu, @Vergi, @Tel, @Ulke)";

            _db.KomutCalistir(sql,
                new SqlParameter("@Adi", firmaAdi.Trim()),
                new SqlParameter("@Turu", firmaTuru),
                new SqlParameter("@Vergi", vergiNo.Trim()),
                new SqlParameter("@Tel", string.IsNullOrWhiteSpace(telefon) ? DBNull.Value : telefon.Trim()),
                new SqlParameter("@Ulke", string.IsNullOrWhiteSpace(ulke) ? DBNull.Value : ulke.Trim()));

            TempData["Basari"] = $"'{firmaAdi}' firması başarıyla eklendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult Guncelle(int firmaId, string? telefon, string? ulke)
    {
        try
        {
            const string sql = "UPDATE Firmalar SET Telefon = @Tel, Ulke = @Ulke WHERE FirmaID = @Id";
            _db.KomutCalistir(sql,
                new SqlParameter("@Tel", string.IsNullOrWhiteSpace(telefon) ? DBNull.Value : telefon.Trim()),
                new SqlParameter("@Ulke", string.IsNullOrWhiteSpace(ulke) ? DBNull.Value : ulke.Trim()),
                new SqlParameter("@Id", firmaId));

            TempData["Basari"] = "Firma iletişim bilgileri güncellendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult Sil(int firmaId)
    {
        try
        {
            _db.KomutCalistir("DELETE FROM Firmalar WHERE FirmaID = @Id", new SqlParameter("@Id", firmaId));
            TempData["Basari"] = "Firma kaydı silindi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = "Bu firmaya bağlı gemi veya konteyner kaydı bulunduğu için silinemez (Foreign Key Kısıtı). Detay: " + ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }
}
