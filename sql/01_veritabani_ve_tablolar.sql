/* =========================================================
   LIMAN KONTEYNER OPERASYON SISTEMI
   01 - Veritabani ve Tablolarin Olusturulmasi
   ========================================================= */

USE master;
GO

-- Veritabani daha once varsa silip yeniden olusturuyoruz
IF DB_ID('LimanKonteynerDB') IS NOT NULL
BEGIN
    ALTER DATABASE LimanKonteynerDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE LimanKonteynerDB;
END
GO

CREATE DATABASE LimanKonteynerDB;
GO

USE LimanKonteynerDB;
GO

/* ---------- 1. FIRMALAR ----------
   Armatorler (gemi sahibi firmalar) ve lojistik firmalari burada tutulur.
   Eskiden firma adi konteyner tablosunda yaziyordu, tekrar eden veri
   olmamasi icin ayri tabloya aldik (3NF). */
CREATE TABLE Firmalar (
    FirmaID     INT IDENTITY(1,1) PRIMARY KEY,
    FirmaAdi    NVARCHAR(100) NOT NULL,
    FirmaTuru   NVARCHAR(20)  NOT NULL,
    VergiNo     CHAR(10)      NOT NULL UNIQUE,
    Telefon     VARCHAR(15),
    Ulke        NVARCHAR(50),
    CONSTRAINT CK_Firmalar_Tur CHECK (FirmaTuru IN (N'Armatör', N'Lojistik'))
);
GO

/* ---------- 2. GEMILER ---------- */
CREATE TABLE Gemiler (
    GemiID       INT IDENTITY(1,1) PRIMARY KEY,
    GemiAdi      NVARCHAR(100) NOT NULL,
    IMONo        CHAR(7)       NOT NULL UNIQUE,   -- her geminin benzersiz IMO numarasi
    Bayrak       NVARCHAR(50),
    KapasiteTEU  INT           NOT NULL,
    FirmaID      INT           NOT NULL,          -- geminin sahibi (armator)
    CONSTRAINT CK_Gemiler_Kapasite CHECK (KapasiteTEU > 0),
    CONSTRAINT FK_Gemiler_Firmalar FOREIGN KEY (FirmaID) REFERENCES Firmalar(FirmaID)
);
GO

/* ---------- 3. RIHTIMLAR ---------- */
CREATE TABLE Rihtimlar (
    RihtimID     INT IDENTITY(1,1) PRIMARY KEY,
    RihtimAdi    NVARCHAR(50) NOT NULL UNIQUE,
    UzunlukMetre INT          NOT NULL,
    Durum        NVARCHAR(20) NOT NULL DEFAULT N'Müsait',
    CONSTRAINT CK_Rihtimlar_Uzunluk CHECK (UzunlukMetre > 0),
    CONSTRAINT CK_Rihtimlar_Durum   CHECK (Durum IN (N'Müsait', N'Dolu', N'Bakımda'))
);
GO

/* ---------- 4. SAHA BLOKLARI ----------
   Konteynerlerin limanda bekletildigi depolama alanlari. */
CREATE TABLE Saha_Bloklari (
    BlokID        INT IDENTITY(1,1) PRIMARY KEY,
    BlokKodu      VARCHAR(10)  NOT NULL UNIQUE,
    BlokTipi      NVARCHAR(20) NOT NULL,
    Kapasite      INT          NOT NULL,
    DoluKapasite  INT          NOT NULL DEFAULT 0,
    CONSTRAINT CK_Bloklar_Tip      CHECK (BlokTipi IN (N'Standart', N'Soğutmalı', N'Tehlikeli Madde')),
    CONSTRAINT CK_Bloklar_Kapasite CHECK (Kapasite > 0),
    CONSTRAINT CK_Bloklar_Doluluk  CHECK (DoluKapasite >= 0 AND DoluKapasite <= Kapasite)
);
GO

/* ---------- 5. KONTEYNERLER ----------
   BlokID: konteyner su an sahadaysa hangi blokta oldugu (degilse NULL). */
CREATE TABLE Konteynerler (
    KonteynerID  INT IDENTITY(1,1) PRIMARY KEY,
    KonteynerNo  CHAR(11)      NOT NULL UNIQUE,   -- ornek: MSKU1000011
    Tip          VARCHAR(10)   NOT NULL,
    Agirlik      DECIMAL(10,2) NOT NULL,          -- kg cinsinden
    FirmaID      INT           NOT NULL,
    BlokID       INT           NULL,
    Durum        NVARCHAR(20)  NOT NULL DEFAULT N'Gemide',
    CONSTRAINT CK_Konteyner_Tip     CHECK (Tip IN ('20ft', '40ft', '40ft HC', 'Reefer')),
    CONSTRAINT CK_Konteyner_Agirlik CHECK (Agirlik > 0 AND Agirlik <= 32500),
    CONSTRAINT CK_Konteyner_Durum   CHECK (Durum IN (N'Gemide', N'Sahada', N'Çıkış Yaptı')),
    -- sahadaysa blogu olmali, sahada degilse blogu olmamali
    CONSTRAINT CK_Konteyner_BlokDurum CHECK (
        (Durum = N'Sahada' AND BlokID IS NOT NULL) OR
        (Durum <> N'Sahada' AND BlokID IS NULL)
    ),
    CONSTRAINT FK_Konteyner_Firmalar FOREIGN KEY (FirmaID) REFERENCES Firmalar(FirmaID),
    CONSTRAINT FK_Konteyner_Bloklar  FOREIGN KEY (BlokID)  REFERENCES Saha_Bloklari(BlokID)
);
GO

/* ---------- 6. VINCLER ----------
   STS: rihtim vinci (gemi <-> rihtim), RTG: saha vinci, Reach Stacker: kapi islemleri */
CREATE TABLE Vincler (
    VincID    INT IDENTITY(1,1) PRIMARY KEY,
    VincAdi   VARCHAR(20)  NOT NULL UNIQUE,
    VincTipi  VARCHAR(20)  NOT NULL,
    Durum     NVARCHAR(20) NOT NULL DEFAULT N'Aktif',
    CONSTRAINT CK_Vincler_Tip   CHECK (VincTipi IN ('STS', 'RTG', 'Reach Stacker')),
    CONSTRAINT CK_Vincler_Durum CHECK (Durum IN (N'Aktif', N'Arızalı', N'Bakımda'))
);
GO

/* ---------- 7. PERSONELLER ---------- */
CREATE TABLE Personeller (
    PersonelID      INT IDENTITY(1,1) PRIMARY KEY,
    Ad              NVARCHAR(50) NOT NULL,
    Soyad           NVARCHAR(50) NOT NULL,
    TCNo            CHAR(11)     NOT NULL UNIQUE,
    Gorev           NVARCHAR(30) NOT NULL,
    Vardiya         NVARCHAR(10) NOT NULL,
    Telefon         VARCHAR(15),
    IseGirisTarihi  DATE         NOT NULL,
    CONSTRAINT CK_Personel_Gorev   CHECK (Gorev IN (N'Vinç Operatörü', N'Saha Sorumlusu', N'Vardiya Amiri', N'Liman Memuru')),
    CONSTRAINT CK_Personel_Vardiya CHECK (Vardiya IN (N'Sabah', N'Akşam', N'Gece'))
);
GO

/* ---------- 8. GEMI OPERASYONLARI ----------
   Bir geminin bir rihtima yanasip ayrilmasi. AyrilisZamani NULL ise gemi hala limanda. */
CREATE TABLE Gemi_Operasyonlari (
    OperasyonID    INT IDENTITY(1,1) PRIMARY KEY,
    GemiID         INT      NOT NULL,
    RihtimID       INT      NOT NULL,
    YanasmaZamani  DATETIME NOT NULL,
    AyrilisZamani  DATETIME NULL,
    CONSTRAINT CK_Operasyon_Zaman CHECK (AyrilisZamani IS NULL OR AyrilisZamani > YanasmaZamani),
    CONSTRAINT FK_Operasyon_Gemiler   FOREIGN KEY (GemiID)   REFERENCES Gemiler(GemiID),
    CONSTRAINT FK_Operasyon_Rihtimlar FOREIGN KEY (RihtimID) REFERENCES Rihtimlar(RihtimID)
);
GO

/* ---------- 9. KONTEYNER HAREKETLERI ----------
   Tahliye  : gemiden sahaya indirme
   Yukleme  : sahadan gemiye yukleme
   Transfer : saha icinde bloktan bloga tasima
   Giris    : kara yoluyla (tir) limana giris
   Cikis    : kara yoluyla limandan cikis
   OperasyonID sadece Tahliye/Yukleme'de, BlokID sadece hedef blok varsa doludur. */
CREATE TABLE Konteyner_Hareketleri (
    HareketID    INT IDENTITY(1,1) PRIMARY KEY,
    KonteynerID  INT          NOT NULL,
    OperasyonID  INT          NULL,
    BlokID       INT          NULL,
    VincID       INT          NOT NULL,
    PersonelID   INT          NOT NULL,
    IslemTuru    NVARCHAR(20) NOT NULL,
    IslemTarihi  DATETIME     NOT NULL DEFAULT GETDATE(),
    CONSTRAINT CK_Hareket_Tur CHECK (IslemTuru IN (N'Tahliye', N'Yükleme', N'Transfer', N'Giriş', N'Çıkış')),
    CONSTRAINT CK_Hareket_Operasyon CHECK (
        (IslemTuru IN (N'Tahliye', N'Yükleme') AND OperasyonID IS NOT NULL) OR
        (IslemTuru NOT IN (N'Tahliye', N'Yükleme') AND OperasyonID IS NULL)
    ),
    CONSTRAINT CK_Hareket_Blok CHECK (
        (IslemTuru IN (N'Tahliye', N'Transfer', N'Giriş') AND BlokID IS NOT NULL) OR
        (IslemTuru IN (N'Yükleme', N'Çıkış') AND BlokID IS NULL)
    ),
    CONSTRAINT FK_Hareket_Konteyner  FOREIGN KEY (KonteynerID) REFERENCES Konteynerler(KonteynerID),
    CONSTRAINT FK_Hareket_Operasyon  FOREIGN KEY (OperasyonID) REFERENCES Gemi_Operasyonlari(OperasyonID),
    CONSTRAINT FK_Hareket_Blok       FOREIGN KEY (BlokID)      REFERENCES Saha_Bloklari(BlokID),
    CONSTRAINT FK_Hareket_Vinc       FOREIGN KEY (VincID)      REFERENCES Vincler(VincID),
    CONSTRAINT FK_Hareket_Personel   FOREIGN KEY (PersonelID)  REFERENCES Personeller(PersonelID)
);
GO

/* ---------- 10. KONTEYNER SILME LOG ----------
   Trigger ile silinen konteynerlerin kaydi tutulur. */
CREATE TABLE Konteyner_Silme_Log (
    LogID          INT IDENTITY(1,1) PRIMARY KEY,
    KonteynerID    INT,
    KonteynerNo    CHAR(11),
    SilinmeTarihi  DATETIME      NOT NULL DEFAULT GETDATE(),
    Kullanici      NVARCHAR(100) NOT NULL DEFAULT SUSER_SNAME()
);
GO
