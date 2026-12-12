using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using LimanKonteynerWeb.Data;
using LimanKonteynerWeb.Models;

namespace LimanKonteynerWeb.Controllers;

public class HomeController : Controller
{
    private readonly DbHelper _db;

    public HomeController(DbHelper db)
    {
        _db = db;
    }

    public IActionResult Index()
    {
        // Ust ozet kartlari
        ViewBag.SahadakiKonteyner = Convert.ToInt32(_db.TekDegerGetir("SELECT COUNT(*) FROM vw_SahadakiKonteynerler"));
        ViewBag.AktifGemi = Convert.ToInt32(_db.TekDegerGetir("SELECT COUNT(*) FROM vw_AktifGemiOperasyonlari"));
        ViewBag.MusaitRihtim = Convert.ToInt32(_db.TekDegerGetir("SELECT COUNT(*) FROM Rihtimlar WHERE Durum = N'Müsait'"));
        ViewBag.ToplamHareket = Convert.ToInt32(_db.TekDegerGetir("SELECT COUNT(*) FROM Konteyner_Hareketleri"));

        // View'lardan canli tablolar
        ViewBag.AktifOperasyonlar = _db.SorguCalistir("SELECT * FROM vw_AktifGemiOperasyonlari ORDER BY YanasmaZamani DESC");
        ViewBag.BlokDoluluk = _db.SorguCalistir("SELECT * FROM vw_BlokDoluluk ORDER BY BlokKodu");
        ViewBag.SonHareketler = _db.SorguCalistir("SELECT TOP 10 * FROM vw_HareketDetay ORDER BY IslemTarihi DESC, HareketID DESC");

        return View();
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
    }
}
