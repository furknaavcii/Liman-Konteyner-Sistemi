# Liman Konteyner Operasyon Sistemi

Veritabanı Yönetimi dersi projesi. Limandaki gemi yanaşma/ayrılma işlemlerini, konteynerlerin tahliye, yükleme ve saha içi hareketlerini, saha bloklarının doluluğunu, vinçleri ve personeli takip eden bir SQL Server veritabanı.

## Dosyalar (`sql/` klasörü)
Dosyalar aşağıdaki sırayla çalıştırılmalıdır:

| Dosya | İçerik |
|---|---|
| `01_veritabani_ve_tablolar.sql` | Veritabanı, tablolar, PK / FK / CHECK / UNIQUE kısıtları |
| `02_ornek_veriler.sql` | Örnek veriler |
| `03_sorgular.sql` | JOIN, GROUP BY, HAVING ve alt sorgu örnekleri |
| `04_viewlar.sql` | View'lar |
| `05_fonksiyonlar_ve_procedureler.sql` | Fonksiyonlar ve stored procedure'ler |
| `06_triggerlar.sql` | Trigger'lar |

## Tablolar
1. **Firmalar**: Armatörler ve lojistik firmaları
2. **Gemiler**: Gemi adı, IMO numarası, bayrak, TEU kapasitesi, sahibi olan firma
3. **Rihtimlar**: Rıhtım adı, uzunluğu, durumu (Müsait / Dolu / Bakımda)
4. **Saha_Bloklari**: Depolama blokları, tipi (Standart / Soğutmalı / Tehlikeli Madde), kapasite ve doluluk
5. **Konteynerler**: Konteyner no, tip, ağırlık, firma, bulunduğu blok, durum (Gemide / Sahada / Çıkış Yaptı)
6. **Vincler**: STS (rıhtım), RTG (saha) ve Reach Stacker vinçleri
7. **Personeller**: Vinç operatörleri, saha sorumluları, vardiya amirleri, liman memurları
8. **Gemi_Operasyonlari**: Hangi geminin hangi rıhtıma ne zaman yanaşıp ayrıldığı
9. **Konteyner_Hareketleri**: Tahliye, yükleme, transfer, giriş ve çıkış kayıtları
10. **Konteyner_Silme_Log**: Silinen konteynerlerin kaydı

## İlişkiler
- Firma 1 — N Konteyner, Firma 1 — N Gemi
- Gemi N — M Rıhtım (ara tablo: Gemi_Operasyonlari)
- Konteyner 1 — N Konteyner_Hareketleri
- Saha_Bloklari 1 — N Konteynerler (konteynerin şu anki yeri)
- Vinç, Personel, Gemi_Operasyonu 1 — N Konteyner_Hareketleri

## View'lar
`vw_SahadakiKonteynerler`, `vw_BlokDoluluk`, `vw_AktifGemiOperasyonlari`, `vw_HareketDetay`, `vw_FirmaKonteynerOzet`

## Fonksiyonlar
`fn_BlokDolulukYuzdesi`, `fn_SahadaBeklemeGunu`, `fn_FirmaKonteynerleri`

## Stored Procedure'ler
`sp_GemiYanastir`, `sp_GemiAyrilis`, `sp_KonteynerTahliye`, `sp_KonteynerYukleme`, `sp_KonteynerTransfer`, `sp_KonteynerCikis`, `sp_KonteynerGecmisi`

## Trigger'lar
- `trg_Konteyner_BlokDoluluk`: Konteynerin bloğu değişince blok doluluğunu günceller, kapasite aşılırsa işlemi geri alır
- `trg_Operasyon_RihtimDurum`: Gemi yanaşınca/ayrılınca rıhtım durumunu günceller, dolu rıhtıma ikinci gemi yanaşmasını engeller
- `trg_Konteyner_SilmeLog`: Silinen konteynerleri log tablosuna yazar
- `trg_Hareket_Koruma`: Hareket kayıtlarının silinmesini/değiştirilmesini engeller
