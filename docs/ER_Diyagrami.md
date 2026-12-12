# Varlık-İlişki (ER) Diyagramı

Aşağıdaki ER diyagramı **LimanKonteynerDB** veritabanındaki 10 tabloyu, birincil anahtarları (`PK`), yabancı anahtarları (`FK`), tekil alanları (`UK`) ve tablolar arasındaki kardinalite (1-N, N-M) ilişkilerini göstermektedir.

```mermaid
erDiagram
    Firmalar {
        int FirmaID PK
        nvarchar FirmaAdi
        nvarchar FirmaTuru
        char VergiNo UK
        varchar Telefon
        nvarchar Ulke
    }

    Gemiler {
        int GemiID PK
        nvarchar GemiAdi
        char IMONo UK
        nvarchar Bayrak
        int KapasiteTEU
        int FirmaID FK
    }

    Rihtimlar {
        int RihtimID PK
        nvarchar RihtimAdi UK
        int UzunlukMetre
        nvarchar Durum
    }

    Saha_Bloklari {
        int BlokID PK
        varchar BlokKodu UK
        nvarchar BlokTipi
        int Kapasite
        int DoluKapasite
    }

    Konteynerler {
        int KonteynerID PK
        char KonteynerNo UK
        varchar Tip
        decimal Agirlik
        int FirmaID FK
        int BlokID FK
        nvarchar Durum
    }

    Vincler {
        int VincID PK
        varchar VincAdi UK
        varchar VincTipi
        nvarchar Durum
    }

    Personeller {
        int PersonelID PK
        nvarchar Ad
        nvarchar Soyad
        char TCNo UK
        nvarchar Gorev
        nvarchar Vardiya
        varchar Telefon
        date IseGirisTarihi
    }

    Gemi_Operasyonlari {
        int OperasyonID PK
        int GemiID FK
        int RihtimID FK
        datetime YanasmaZamani
        datetime AyrilisZamani
    }

    Konteyner_Hareketleri {
        int HareketID PK
        int KonteynerID FK
        int OperasyonID FK
        int BlokID FK
        int VincID FK
        int PersonelID FK
        nvarchar IslemTuru
        datetime IslemTarihi
    }

    Konteyner_Silme_Log {
        int LogID PK
        int KonteynerID
        char KonteynerNo
        datetime SilinmeTarihi
        nvarchar Kullanici
    }

    Firmalar ||--o{ Gemiler : "sahip olur (1-N)"
    Firmalar ||--o{ Konteynerler : "ait olur (1-N)"
    Saha_Bloklari ||--o{ Konteynerler : "barindirir (1-N)"
    Gemiler ||--o{ Gemi_Operasyonlari : "yanasir (1-N)"
    Rihtimlar ||--o{ Gemi_Operasyonlari : "agirlar (1-N)"
    Konteynerler ||--o{ Konteyner_Hareketleri : "gecmisi tutulur (1-N)"
    Gemi_Operasyonlari ||--o{ Konteyner_Hareketleri : "tahliye ve yukleme (1-N)"
    Saha_Bloklari ||--o{ Konteyner_Hareketleri : "hedef blok (1-N)"
    Vincler ||--o{ Konteyner_Hareketleri : "kullanilir (1-N)"
    Personeller ||--o{ Konteyner_Hareketleri : "islemi yapar (1-N)"
```

## Tablo İlişkileri Özeti

1. **Firmalar — Gemiler (1-N):** Bir armatör firmanın birden fazla gemisi olabilir; her gemi tek bir firmaya aittir (`Gemiler.FirmaID`).
2. **Firmalar — Konteynerler (1-N):** Bir firmanın birden fazla konteyneri olabilir; her konteyner tek bir firmaya kayıtlıdır (`Konteynerler.FirmaID`).
3. **Gemiler — Rıhtımlar (N-M -> `Gemi_Operasyonlari`):** Bir gemi farklı tarihlerde farklı rıhtımlara yanaşabilir, bir rıhtıma da zaman içinde birçok gemi yanaşabilir. Bu çoktan-çoğa ilişki `Gemi_Operasyonlari` ara tablosu ile iki adet 1-N ilişkiye ayrılmıştır.
4. **Saha_Bloklari — Konteynerler (1-N):** Bir saha bloğunda aynı anda kapasitesi kadar çok sayıda konteyner bulunabilir; sahada olan bir konteyner ise aynı anda tek bir bloktadır (`Konteynerler.BlokID`). Gemide veya çıkış yapmış konteynerlerde bu alan `NULL` değer alır.
5. **Konteyner_Hareketleri Bağlantıları:** Her hareket kaydı hangi konteynerin (`KonteynerID`), hangi vinçle (`VincID`), hangi personel tarafından (`PersonelID`), gerekiyorsa hangi gemi operasyonunda (`OperasyonID`) ve hangi hedef bloğa (`BlokID`) taşındığını izler.
6. **Konteyner_Silme_Log (Denetim Tablosu):** `Konteynerler` tablosundan kayıt silindiğinde `trg_Konteyner_SilmeLog` trigger'ı tarafından otomatik doldurulur.
