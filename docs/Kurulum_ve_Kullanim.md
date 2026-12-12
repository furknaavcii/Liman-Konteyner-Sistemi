# Kurulum ve Kullanım Kılavuzu

Bu kılavuz **Liman Konteyner Operasyon Sistemi** veritabanının SQL Server üzerinde kurulmasını ve ASP.NET Core MVC yönetim panelinin çalıştırılmasını adım adım açıklar.

## 1. Gereksinimler
- **Microsoft SQL Server** (SQL Server Express veya Developer Edition) ve isteğe bağlı **SSMS**
- **.NET SDK** (`dotnet --version`)

## 2. Veritabanı Kurulumu (`sql/` Klasörü)
SSMS üzerinden veya `sqlcmd` ile dosyaları aşağıdaki sırayla çalıştırın:

1. `sql/01_veritabani_ve_tablolar.sql` — `LimanKonteynerDB` veritabanını ve 10 tabloyu kısıtlarıyla oluşturur.
2. `sql/02_ornek_veriler.sql` — 20 firma, 25 gemi, 10 rıhtım, 12 saha bloğu, 12 vinç, 25 personel, 30 gemi operasyonu, 120 konteyner ve 173 hareket kaydını ekler.
3. `sql/04_viewlar.sql` — 5 adet görünümü (`VIEW`) oluşturur.
4. `sql/05_fonksiyonlar_ve_procedureler.sql` — 3 fonksiyon ve 7 stored procedure'ü oluşturur.
5. `sql/06_triggerlar.sql` — 4 trigger'ı oluşturur.
6. `sql/03_sorgular.sql` — İsteğe bağlı örnek analiz ve raporlama sorgularını içerir.

## 3. Web Uygulamasını Çalıştırma (`src/LimanKonteynerWeb`)

1. `src/LimanKonteynerWeb/appsettings.json` dosyasındaki `LimanDB` bağlantı cümlesinde yer alan `Server` adını kendi SQL Server örneğinize göre kontrol edin (örn. `.\SQLEXPRESS01` veya `.\SQLEXPRESS`):
   ```json
   "ConnectionStrings": {
     "LimanDB": "Server=.\\SQLEXPRESS01;Database=LimanKonteynerDB;Trusted_Connection=True;TrustServerCertificate=True;"
   }
   ```
2. Terminalde proje klasörüne gidip uygulamayı başlatın:
   ```powershell
   cd src\LimanKonteynerWeb
   dotnet run
   ```
3. Tarayıcıdan terminalde yazan adresi (örn. `http://localhost:5150`) açın.

## 4. Uygulama Ekranları ve Veritabanı Nesneleri Eşleşmesi

| Ekran | Kullanılan SQL Tablo / View / Fonksiyon / SP / Trigger |
|---|---|
| **Özet Panel (Dashboard)** | `vw_SahadakiKonteynerler`, `vw_AktifGemiOperasyonlari`, `vw_BlokDoluluk`, `vw_HareketDetay` |
| **Firmalar** | `Firmalar`, `vw_FirmaKonteynerOzet`, `CK_Firmalar_Tur` |
| **Gemiler** | `Gemiler`, `Firmalar`, `Gemi_Operasyonlari` |
| **Saha, Rıhtım, Vinç & Personel** | `Rihtimlar`, `Saha_Bloklari`, `dbo.fn_BlokDolulukYuzdesi`, `Vincler`, `Personeller` |
| **Konteynerler & Geçmiş** | `Konteynerler`, `dbo.fn_SahadaBeklemeGunu`, `sp_KonteynerGecmisi`, `trg_Konteyner_SilmeLog` |
| **Gemi Yanaşma / Ayrılış** | `sp_GemiYanastir`, `sp_GemiAyrilis`, `trg_Operasyon_RihtimDurum` |
| **Tahliye / Yükleme / Transfer / Çıkış** | `sp_KonteynerTahliye`, `sp_KonteynerYukleme`, `sp_KonteynerTransfer`, `sp_KonteynerCikis`, `trg_Konteyner_BlokDoluluk` |
| **Raporlar & Silme Logları** | `dbo.fn_FirmaKonteynerleri`, `Konteyner_Silme_Log`, `trg_Hareket_Koruma` |
