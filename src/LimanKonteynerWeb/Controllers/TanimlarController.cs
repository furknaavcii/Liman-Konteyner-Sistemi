using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using LimanKonteynerWeb.Data;

namespace LimanKonteynerWeb.Controllers;

public class TanimlarController : Controller
{
    private readonly DbHelper _db;

    public TanimlarController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index()
    {
        ViewBag.Rihtimlar = _db.SorguCalistir("SELECT * FROM Rihtimlar ORDER BY RihtimID");

        // Skaler fonksiyon dbo.fn_BlokDolulukYuzdesi kullanimi
        ViewBag.Bloklar = _db.SorguCalistir(@"
            SELECT BlokID, BlokKodu, BlokTipi, Kapasite, DoluKapasite,
                   dbo.fn_BlokDolulukYuzdesi(BlokID) AS FonksiyonYuzde
            FROM Saha_Bloklari
            ORDER BY BlokKodu");

        ViewBag.Vincler = _db.SorguCalistir("SELECT * FROM Vincler ORDER BY VincID");
        ViewBag.Personeller = _db.SorguCalistir("SELECT * FROM Personeller ORDER BY PersonelID DESC");

        return View();
    }

    [HttpPost]
    public IActionResult RihtimDurumGuncelle(int rihtimId, string durum)
    {
        try
        {
            // Aktif gemi varsa bakima alinmasini engelle
            var aktifVar = Convert.ToInt32(_db.TekDegerGetir(
                "SELECT COUNT(*) FROM Gemi_Operasyonlari WHERE RihtimID = @Id AND AyrilisZamani IS NULL",
                new SqlParameter("@Id", rihtimId)));

            if (aktifVar > 0)
            {
                TempData["Hata"] = "Üzerinde aktif gemi operasyonu bulunan rıhtımın durumu manuel değiştirilemez!";
                return RedirectToAction(nameof(Index));
            }

            _db.KomutCalistir("UPDATE Rihtimlar SET Durum = @Durum WHERE RihtimID = @Id",
                new SqlParameter("@Durum", durum),
                new SqlParameter("@Id", rihtimId));

            TempData["Basari"] = "Rıhtım durumu güncellendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult VincDurumGuncelle(int vincId, string durum)
    {
        try
        {
            _db.KomutCalistir("UPDATE Vincler SET Durum = @Durum WHERE VincID = @Id",
                new SqlParameter("@Durum", durum),
                new SqlParameter("@Id", vincId));

            TempData["Basari"] = "Vinç durumu güncellendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult VincEkle(string vincAdi, string vincTipi, string durum)
    {
        try
        {
            _db.KomutCalistir(
                "INSERT INTO Vincler (VincAdi, VincTipi, Durum) VALUES (@Ad, @Tip, @Durum)",
                new SqlParameter("@Ad", vincAdi.Trim()),
                new SqlParameter("@Tip", vincTipi),
                new SqlParameter("@Durum", durum));

            TempData["Basari"] = $"'{vincAdi}' vinci eklendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult PersonelEkle(string ad, string soyad, string tcNo, string gorev, string vardiya, string? telefon)
    {
        try
        {
            const string sql = @"
                INSERT INTO Personeller (Ad, Soyad, TCNo, Gorev, Vardiya, Telefon, IseGirisTarihi)
                VALUES (@Ad, @Soyad, @Tc, @Gorev, @Vardiya, @Tel, CAST(GETDATE() AS DATE))";

            _db.KomutCalistir(sql,
                new SqlParameter("@Ad", ad.Trim()),
                new SqlParameter("@Soyad", soyad.Trim()),
                new SqlParameter("@Tc", tcNo.Trim()),
                new SqlParameter("@Gorev", gorev),
                new SqlParameter("@Vardiya", vardiya),
                new SqlParameter("@Tel", string.IsNullOrWhiteSpace(telefon) ? DBNull.Value : telefon.Trim()));

            TempData["Basari"] = $"{ad} {soyad} personel listesine eklendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }
}
