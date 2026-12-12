# Normalizasyon Analizi (1NF, 2NF, 3NF)

Liman Konteyner Operasyon Sistemi veritabanı tasarlanırken veri tekrarını (redundancy) önlemek ve ekleme, silme, güncelleme anomalilerini ortadan kaldırmak için tablolar **Üçüncü Normal Form (3NF)** kurallarına uygun şekilde ayrıştırılmıştır.

---

## 1. Birinci Normal Form (1NF)

**Kural:** Her hücre tek (atomik) bir değer içermeli, tekrarlayan kolon grupları bulunmamalı ve her tablonun benzersiz bir birincil anahtarı (`PRIMARY KEY`) olmalıdır.

### Uygulanan Düzenlemeler
- **Atomik Ad ve Soyad:** `Personeller` tablosunda `AdSoyad` tek sütunda tutulmak yerine `Ad` ve `Soyad` olarak iki ayrı atomik sütuna bölünmüştür.
- **Tekrarlayan Hareket Kolonlarının Ayrılması:** Bir konteynerin üzerinde `Hareket1_Tarih`, `Hareket2_Tarih` gibi tekrarlayan sütunlar açmak yerine her işlem ayrı satır olacak şekilde `Konteyner_Hareketleri` tablosuna taşınmıştır.
- **Birincil Anahtarlar:** Tüm tablolarda `IDENTITY(1,1)` tabanlı tekil birincil anahtarlar (`FirmaID`, `GemiID`, `KonteynerID`, `HareketID` vb.) tanımlanmıştır.

---

## 2. İkinci Normal Form (2NF)

**Kural:** Tablo 1NF olmalı ve anahtar olmayan tüm alanlar birincil anahtarın **tamamına** bağımlı olmalıdır (kısmi bağımlılık bulunmamalıdır).

### Uygulanan Düzenlemeler
- **Gemi — Rıhtım Çoktan-Çoğa İlişkisi (`Gemi_Operasyonlari`):**
  - Eğer `(GemiID, RihtimID, YanasmaZamani)` birleşik anahtarıyla aynı tabloda `GemiAdi`, `Bayrak`, `RihtimAdi`, `UzunlukMetre` bilgileri tutulsaydı; `GemiAdi` yalnızca `GemiID`'ye, `RihtimAdi` ise yalnızca `RihtimID`'ye kısmi bağımlı olacaktı.
  - Gemiye ait özellikler `Gemiler` tablosuna, rıhtıma ait özellikler `Rihtimlar` tablosuna ayrılmış; `Gemi_Operasyonlari` tablosunda yalnızca operasyona özgü `OperasyonID`, `GemiID`, `RihtimID`, `YanasmaZamani` ve `AyrilisZamani` alanları bırakılmıştır.
- **Konteyner Hareketleri:**
  - Hareket tablosunda konteynerin ağırlığı veya tipi, vincin tipi ya da personelin görevi tekrar yazılmamış; yalnızca ilgili tabloların yabancı anahtarları (`KonteynerID`, `VincID`, `PersonelID`, `BlokID`, `OperasyonID`) ve harekete ait `IslemTuru`, `IslemTarihi` tutulmuştur.

---

## 3. Üçüncü Normal Form (3NF)

**Kural:** Tablo 2NF olmalı ve anahtar olmayan hiçbir sütun, anahtar olmayan başka bir sütuna **geçişli (transitive) bağımlı** olmamalıdır.

### Uygulanan Düzenlemeler
- **Firma Bilgilerinin Ayrıştırılması (`Firmalar` Tablosu):**
  - İlk taslakta `Konteynerler` tablosu içinde doğrudan `FirmaAdi` metin alanı yer alıyordu. Buna ek olarak firmanın vergi numarası, ülkesi ve telefonu da eklendiğinde `KonteynerID -> FirmaID -> (FirmaAdi, VergiNo, Telefon, Ulke)` şeklinde geçişli bağımlılık oluşur.
  - Aynı firma 20 farklı konteynerde tekrar yazıldığında bir telefon değişikliği 20 satırda güncelleme gerektirir (güncelleme anomalisi) veya tüm konteynerleri silinen bir firmanın bilgisi kaybolur (silme anomalisi).
  - Bu nedenle `Firmalar` ayrı bir tablo haline getirilmiş, hem `Gemiler` hem de `Konteynerler` tablolarından yalnızca `FirmaID` yabancı anahtarı ile referans verilmiştir.
- **Türetilmiş/Hesaplanan Alanların Fonksiyon ve View'lara Bırakılması:**
  - Saha bloğunun boş kapasitesi ve doluluk yüzdesi tabloda ayrı sütun olarak tutulmamış (`vw_BlokDoluluk` ve `fn_BlokDolulukYuzdesi` ile hesaplanmaktadır).
  - Konteynerin sahada kaç gündür beklediği sürekli değişen bir değer olduğundan tabloda saklanmamış, `fn_SahadaBeklemeGunu` fonksiyonu ile hareket tarihinden dinamik hesaplanmıştır.
  - `Saha_Bloklari.DoluKapasite` alanı ise kapasite aşımı kontrolünü (`CK_Bloklar_Doluluk`) tablo seviyesinde anlık zorlayabilmek amacıyla tutulmuş ve `trg_Konteyner_BlokDoluluk` trigger'ı ile otomatik senkronize edilmiştir.
