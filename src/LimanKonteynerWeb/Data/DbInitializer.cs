using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;

namespace LimanKonteynerWeb.Data;

/// <summary>
/// Bos bir bulut veya yerel SQL Server veritabanina ilk baglantida
/// tablo, ornek veri, view, fonksiyon, stored procedure ve trigger scriptlerini otomatik kurar.
/// </summary>
public static class DbInitializer
{
    private static readonly string[] KurulumDosyalari =
    [
        "01_veritabani_ve_tablolar.sql",
        "02_ornek_veriler.sql",
        "04_viewlar.sql",
        "05_fonksiyonlar_ve_procedureler.sql",
        "06_triggerlar.sql"
    ];

    public static void VeritabaniHazirla(IServiceProvider services, string contentRootPath)
    {
        using var scope = services.CreateScope();
        var logger = scope.ServiceProvider.GetRequiredService<ILoggerFactory>().CreateLogger("DbInitializer");
        var db = scope.ServiceProvider.GetRequiredService<DbHelper>();

        try
        {
            var tabloSayisi = Convert.ToInt32(db.TekDegerGetir(
                "SELECT COUNT(*) FROM sys.tables WHERE name = 'Firmalar'"));

            if (tabloSayisi > 0)
            {
                return; // Veritabani zaten kurulu
            }

            var sqlKlasoru = Path.Combine(contentRootPath, "sql");
            if (!Directory.Exists(sqlKlasoru))
            {
                sqlKlasoru = Path.Combine(AppContext.BaseDirectory, "sql");
            }
            if (!Directory.Exists(sqlKlasoru))
            {
                sqlKlasoru = Path.GetFullPath(Path.Combine(contentRootPath, "..", "..", "sql"));
            }

            if (!Directory.Exists(sqlKlasoru))
            {
                logger.LogWarning("SQL script klasoru bulunamadi: {Path}", sqlKlasoru);
                return;
            }

            using var conn = db.BaglantiAc();

            foreach (var dosyaAdi in KurulumDosyalari)
            {
                var tamYol = Path.Combine(sqlKlasoru, dosyaAdi);
                if (!File.Exists(tamYol))
                {
                    continue;
                }

                var icerik = File.ReadAllText(tamYol, Encoding.UTF8);
                var bloklar = Regex.Split(icerik, @"^\s*GO\s*$", RegexOptions.Multiline | RegexOptions.IgnoreCase);

                foreach (var hamBlok in bloklar)
                {
                    var blok = hamBlok.Trim();
                    if (string.IsNullOrWhiteSpace(blok) || VeritabaniSecimKomutuMu(blok))
                    {
                        continue;
                    }

                    using var cmd = new SqlCommand(blok, conn)
                    {
                        CommandTimeout = 120
                    };
                    cmd.ExecuteNonQuery();
                }

                logger.LogInformation("SQL kurulum dosyasi tamamlandi: {File}", dosyaAdi);
            }
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Otomatik veritabani kurulumu sirasinda hata olustu.");
        }
    }

    private static bool VeritabaniSecimKomutuMu(string sqlBlok)
    {
        // Yorum satirlarini temizleyip USE / CREATE DATABASE / DROP DATABASE komutlarini atla
        var temiz = Regex.Replace(sqlBlok, @"/\*[\s\S]*?\*/", string.Empty);
        temiz = Regex.Replace(temiz, @"--.*$", string.Empty, RegexOptions.Multiline).Trim();

        if (string.IsNullOrWhiteSpace(temiz))
        {
            return true;
        }

        return temiz.StartsWith("USE ", StringComparison.OrdinalIgnoreCase)
            || temiz.StartsWith("CREATE DATABASE", StringComparison.OrdinalIgnoreCase)
            || temiz.Contains("DROP DATABASE LimanKonteynerDB", StringComparison.OrdinalIgnoreCase);
    }
}
