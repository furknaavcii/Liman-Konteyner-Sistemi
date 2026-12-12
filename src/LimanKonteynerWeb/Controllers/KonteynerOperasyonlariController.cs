using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using LimanKonteynerWeb.Data;

namespace LimanKonteynerWeb.Controllers;

public class KonteynerOperasyonlariController : Controller
{
    private readonly DbHelper _db;

    public KonteynerOperasyonlariController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index()
    {
        ViewBag.GemidekiKonteynerler = _db.SorguCalistir(
            "SELECT KonteynerID, KonteynerNo, Tip FROM Konteynerler WHERE Durum = N'Gemide' ORDER BY KonteynerNo");

        ViewBag.SahadakiKonteynerler = _db.SorguCalistir(@"
            SELECT k.KonteynerID, k.KonteynerNo, k.Tip, b.BlokKodu
            FROM Konteynerler k
            INNER JOIN Saha_Bloklari b ON k.BlokID = b.BlokID
            WHERE k.Durum = N'Sahada'
            ORDER BY k.KonteynerNo");

        ViewBag.AktifOperasyonlar = _db.SorguCalistir(
            "SELECT OperasyonID, GemiAdi, RihtimAdi FROM vw_AktifGemiOperasyonlari ORDER BY OperasyonID DESC");

        ViewBag.Bloklar = _db.SorguCalistir(
            "SELECT BlokID, BlokKodu, BlokTipi, DoluKapasite, Kapasite FROM Saha_Bloklari ORDER BY BlokKodu");

        ViewBag.Vincler = _db.SorguCalistir(
            "SELECT VincID, VincAdi, VincTipi, Durum FROM Vincler ORDER BY VincID");

        ViewBag.Personeller = _db.SorguCalistir(
            "SELECT PersonelID, Ad + ' ' + Soyad AS AdSoyad, Gorev FROM Personeller ORDER BY Ad");

        ViewBag.SonIslemler = _db.SorguCalistir(
            "SELECT TOP 15 * FROM vw_HareketDetay ORDER BY IslemTarihi DESC, HareketID DESC");

        return View();
    }

    [HttpPost]
    public IActionResult Tahliye(int konteynerId, int operasyonId, int blokId, int vincId, int personelId)
    {
        try
        {
            _db.ProsedurCalistir("sp_KonteynerTahliye",
                new SqlParameter("@KonteynerID", konteynerId),
                new SqlParameter("@OperasyonID", operasyonId),
                new SqlParameter("@BlokID", blokId),
                new SqlParameter("@VincID", vincId),
                new SqlParameter("@PersonelID", personelId));

            TempData["Basari"] = "sp_KonteynerTahliye tamamlandı. Konteyner sahaya indirildi ve blok doluluğu trigger ile artırıldı.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult Yukleme(int konteynerId, int operasyonId, int vincId, int personelId)
    {
        try
        {
            _db.ProsedurCalistir("sp_KonteynerYukleme",
                new SqlParameter("@KonteynerID", konteynerId),
                new SqlParameter("@OperasyonID", operasyonId),
                new SqlParameter("@VincID", vincId),
                new SqlParameter("@PersonelID", personelId));

            TempData["Basari"] = "sp_KonteynerYukleme tamamlandı. Konteyner gemiye yüklendi ve blok doluluğu trigger ile düşürüldü.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult Transfer(int konteynerId, int yeniBlokId, int vincId, int personelId)
    {
        try
        {
            _db.ProsedurCalistir("sp_KonteynerTransfer",
                new SqlParameter("@KonteynerID", konteynerId),
                new SqlParameter("@YeniBlokID", yeniBlokId),
                new SqlParameter("@VincID", vincId),
                new SqlParameter("@PersonelID", personelId));

            TempData["Basari"] = "sp_KonteynerTransfer tamamlandı. Eski ve yeni blok dolulukları trigger ile otomatik güncellendi.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    public IActionResult Cikis(int konteynerId, int vincId, int personelId)
    {
        try
        {
            _db.ProsedurCalistir("sp_KonteynerCikis",
                new SqlParameter("@KonteynerID", konteynerId),
                new SqlParameter("@VincID", vincId),
                new SqlParameter("@PersonelID", personelId));

            TempData["Basari"] = "sp_KonteynerCikis tamamlandı. Konteyner kara yoluyla limandan çıkış yaptı.";
        }
        catch (SqlException ex)
        {
            TempData["Hata"] = ex.Message;
        }

        return RedirectToAction(nameof(Index));
    }
}
