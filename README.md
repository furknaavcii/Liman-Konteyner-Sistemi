# Liman Konteyner Operasyon Sistemi

**Canlı Web Uygulaması (7/24 Demo):** https://limankonteynersistemi.runasp.net

Veritabanı Yönetimi dersi projesi. Limandaki gemi yanaşma/ayrılma işlemlerini, konteynerlerin tahliye, yükleme, saha içi transfer ve çıkış hareketlerini, saha bloklarının doluluğunu, vinçleri ve personeli yöneten **SQL Server** veritabanı ve **ASP.NET Core MVC (ADO.NET)** web yönetim panelidir.

## Proje Klasör Yapısı

| Klasör / Dosya | Açıklama |
|---|---|
| `sql/01_veritabani_ve_tablolar.sql` | Veritabanı, 10 tablo ve `PK` / `FK` / `CHECK` / `UNIQUE` kısıtları |
| `sql/02_ornek_veriler.sql` | Genişletilmiş tutarlı veri seti (120 konteyner, 173 hareket, 30 gemi operasyonu vb.) |
| `sql/03_sorgular.sql` | 17 adet `JOIN`, `GROUP BY`, `HAVING` ve alt sorgu örneği |
| `sql/04_viewlar.sql` | 5 adet `VIEW` tanımı |
| `sql/05_fonksiyonlar_ve_procedureler.sql` | 3 fonksiyon ve 7 stored procedure |
| `sql/06_triggerlar.sql` | 4 adet `TRIGGER` tanımı |
| `docs/ER_Diyagrami.md` | Mermaid tabanlı Varlık-İlişki (ER) diyagramı ve kardinalite açıklamaları |
| `docs/Normalizasyon.md` | 1NF, 2NF ve 3NF normalizasyon adımları |
| `docs/Kurulum_ve_Kullanim.md` | Veritabanı ve web arayüzü kurulum / kullanım kılavuzu |
| `src/LimanKonteynerWeb/` | SQL Server'a ADO.NET (`Microsoft.Data.SqlClient`) ile bağlanan ASP.NET Core MVC web uygulaması |

## Veritabanı Tabloları (10 Tablo)
1. **Firmalar**: Armatörler ve lojistik firmaları (20 kayıt)
2. **Gemiler**: Gemi adı, IMO numarası, bayrak, TEU kapasitesi, armatör firma (25 kayıt)
3. **Rihtimlar**: Rıhtım adı, uzunluğu, durumu (`Müsait` / `Dolu` / `Bakımda`) (10 kayıt)
4. **Saha_Bloklari**: Depolama blokları (`Standart` / `Soğutmalı` / `Tehlikeli Madde`), kapasite ve doluluk (12 kayıt)
5. **Konteynerler**: Konteyner no, tip, ağırlık, firma, bulunduğu blok, durum (`Gemide` / `Sahada` / `Çıkış Yaptı`) (120 kayıt)
6. **Vincler**: `STS` (rıhtım), `RTG` (saha) ve `Reach Stacker` vinçleri (12 kayıt)
7. **Personeller**: Vinç operatörleri, saha sorumluları, vardiya amirleri, liman memurları (25 kayıt)
8. **Gemi_Operasyonlari**: Hangi geminin hangi rıhtıma ne zaman yanaşıp ayrıldığı (30 kayıt)
9. **Konteyner_Hareketleri**: Tahliye, yükleme, transfer, giriş ve çıkış kayıtları (173 kayıt)
10. **Konteyner_Silme_Log**: Silinen konteynerlerin denetim kaydı

## View, Fonksiyon, Stored Procedure ve Trigger'lar
- **View'lar:** `vw_SahadakiKonteynerler`, `vw_BlokDoluluk`, `vw_AktifGemiOperasyonlari`, `vw_HareketDetay`, `vw_FirmaKonteynerOzet`
- **Fonksiyonlar:** `fn_BlokDolulukYuzdesi`, `fn_SahadaBeklemeGunu`, `fn_FirmaKonteynerleri`
- **Stored Procedure'ler:** `sp_GemiYanastir`, `sp_GemiAyrilis`, `sp_KonteynerTahliye`, `sp_KonteynerYukleme`, `sp_KonteynerTransfer`, `sp_KonteynerCikis`, `sp_KonteynerGecmisi`
- **Trigger'lar:**
  - `trg_Konteyner_BlokDoluluk`: Konteynerin bloğu değişince blok doluluğunu otomatik günceller, kapasite aşılırsa işlemi geri alır.
  - `trg_Operasyon_RihtimDurum`: Gemi yanaşınca/ayrılınca rıhtım durumunu günceller, dolu rıhtıma ikinci gemi yanaşmasını engeller.
  - `trg_Konteyner_SilmeLog`: Silinen konteynerleri `Konteyner_Silme_Log` tablosuna kaydeder.
  - `trg_Hareket_Koruma`: Hareket geçmişi kayıtlarının silinmesini ve değiştirilmesini engeller (`INSTEAD OF UPDATE, DELETE`).

## Web Uygulamasını Çalıştırma
```powershell
cd src\LimanKonteynerWeb
dotnet run
```
Detaylı kurulum adımları için `docs/Kurulum_ve_Kullanim.md` dosyasına bakabilirsiniz.
