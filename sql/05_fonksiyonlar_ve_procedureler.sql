/* =========================================================
   LIMAN KONTEYNER OPERASYON SISTEMI
   05 - Fonksiyonlar ve Stored Procedure'ler
   NOT: Blok doluluklari 06 dosyasindaki trigger ile otomatik guncellenir.
   ========================================================= */

USE LimanKonteynerDB;
GO

/* ================= FONKSIYONLAR ================= */

-- Bir blogun doluluk yuzdesini dondurur
CREATE OR ALTER FUNCTION fn_BlokDolulukYuzdesi (@BlokID INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @Yuzde DECIMAL(5,2);
    SELECT @Yuzde = CAST(DoluKapasite * 100.0 / Kapasite AS DECIMAL(5,2))
    FROM Saha_Bloklari
    WHERE BlokID = @BlokID;
    RETURN @Yuzde;
END
GO

-- Sahadaki bir konteynerin kac gundur sahada bekledigini dondurur
CREATE OR ALTER FUNCTION fn_SahadaBeklemeGunu (@KonteynerID INT)
RETURNS INT
AS
BEGIN
    DECLARE @SonGiris DATETIME;

    IF NOT EXISTS (SELECT 1 FROM Konteynerler WHERE KonteynerID = @KonteynerID AND Durum = N'Sahada')
        RETURN NULL;

    -- sahaya en son ne zaman girdi (tahliye ya da kara yoluyla giris)
    SELECT @SonGiris = MAX(IslemTarihi)
    FROM Konteyner_Hareketleri
    WHERE KonteynerID = @KonteynerID AND IslemTuru IN (N'Tahliye', N'Giriş');

    RETURN DATEDIFF(DAY, @SonGiris, GETDATE());
END
GO

-- Bir firmaya ait konteynerleri tablo olarak dondurur
CREATE OR ALTER FUNCTION fn_FirmaKonteynerleri (@FirmaID INT)
RETURNS TABLE
AS
RETURN (
    SELECT k.KonteynerNo, k.Tip, k.Agirlik, k.Durum, b.BlokKodu
    FROM Konteynerler k
    LEFT JOIN Saha_Bloklari b ON k.BlokID = b.BlokID
    WHERE k.FirmaID = @FirmaID
);
GO

/* ================= STORED PROCEDURE'LER ================= */

-- Gemiyi rihtima yanastirir (yeni operasyon acar)
CREATE OR ALTER PROCEDURE sp_GemiYanastir
    @GemiID   INT,
    @RihtimID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Rihtimlar WHERE RihtimID = @RihtimID AND Durum = N'Müsait')
    BEGIN
        RAISERROR(N'Rıhtım müsait değil!', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM Gemi_Operasyonlari WHERE GemiID = @GemiID AND AyrilisZamani IS NULL)
    BEGIN
        RAISERROR(N'Bu gemi zaten limanda!', 16, 1);
        RETURN;
    END

    INSERT INTO Gemi_Operasyonlari (GemiID, RihtimID, YanasmaZamani)
    VALUES (@GemiID, @RihtimID, GETDATE());
    -- rihtim durumu trigger ile 'Dolu' olur

    PRINT N'Gemi rıhtıma yanaştı.';
END
GO

-- Geminin limandan ayrilmasi
CREATE OR ALTER PROCEDURE sp_GemiAyrilis
    @OperasyonID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Gemi_Operasyonlari WHERE OperasyonID = @OperasyonID AND AyrilisZamani IS NULL)
    BEGIN
        RAISERROR(N'Aktif bir operasyon bulunamadı!', 16, 1);
        RETURN;
    END

    UPDATE Gemi_Operasyonlari
    SET AyrilisZamani = GETDATE()
    WHERE OperasyonID = @OperasyonID;
    -- rihtim durumu trigger ile 'Müsait' olur

    PRINT N'Gemi limandan ayrıldı.';
END
GO

-- Konteyneri gemiden sahaya indirir
CREATE OR ALTER PROCEDURE sp_KonteynerTahliye
    @KonteynerID INT,
    @OperasyonID INT,
    @BlokID      INT,
    @VincID      INT,
    @PersonelID  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Konteynerler WHERE KonteynerID = @KonteynerID AND Durum = N'Gemide')
    BEGIN
        RAISERROR(N'Konteyner gemide değil!', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM Gemi_Operasyonlari WHERE OperasyonID = @OperasyonID AND AyrilisZamani IS NULL)
    BEGIN
        RAISERROR(N'Operasyon aktif değil!', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM Vincler WHERE VincID = @VincID AND VincTipi = 'STS' AND Durum = N'Aktif')
    BEGIN
        RAISERROR(N'Tahliye için aktif bir STS vinci seçilmelidir!', 16, 1);
        RETURN;
    END

    -- reefer (sogutmali) konteynerler sadece sogutmali bloga konabilir
    IF EXISTS (SELECT 1 FROM Konteynerler WHERE KonteynerID = @KonteynerID AND Tip = 'Reefer')
       AND NOT EXISTS (SELECT 1 FROM Saha_Bloklari WHERE BlokID = @BlokID AND BlokTipi = N'Soğutmalı')
    BEGIN
        RAISERROR(N'Reefer konteyner sadece soğutmalı bloğa konabilir!', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Konteyner_Hareketleri (KonteynerID, OperasyonID, BlokID, VincID, PersonelID, IslemTuru)
        VALUES (@KonteynerID, @OperasyonID, @BlokID, @VincID, @PersonelID, N'Tahliye');

        UPDATE Konteynerler
        SET Durum = N'Sahada', BlokID = @BlokID
        WHERE KonteynerID = @KonteynerID;

        COMMIT TRANSACTION;
        PRINT N'Konteyner sahaya indirildi.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @Hata NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@Hata, 16, 1);
    END CATCH
END
GO

-- Konteyneri sahadan gemiye yukler
CREATE OR ALTER PROCEDURE sp_KonteynerYukleme
    @KonteynerID INT,
    @OperasyonID INT,
    @VincID      INT,
    @PersonelID  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Konteynerler WHERE KonteynerID = @KonteynerID AND Durum = N'Sahada')
    BEGIN
        RAISERROR(N'Konteyner sahada değil!', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM Gemi_Operasyonlari WHERE OperasyonID = @OperasyonID AND AyrilisZamani IS NULL)
    BEGIN
        RAISERROR(N'Operasyon aktif değil!', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM Vincler WHERE VincID = @VincID AND VincTipi = 'STS' AND Durum = N'Aktif')
    BEGIN
        RAISERROR(N'Yükleme için aktif bir STS vinci seçilmelidir!', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Konteyner_Hareketleri (KonteynerID, OperasyonID, BlokID, VincID, PersonelID, IslemTuru)
        VALUES (@KonteynerID, @OperasyonID, NULL, @VincID, @PersonelID, N'Yükleme');

        UPDATE Konteynerler
        SET Durum = N'Gemide', BlokID = NULL
        WHERE KonteynerID = @KonteynerID;

        COMMIT TRANSACTION;
        PRINT N'Konteyner gemiye yüklendi.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @Hata NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@Hata, 16, 1);
    END CATCH
END
GO

-- Konteyneri saha icinde baska bloga tasir
CREATE OR ALTER PROCEDURE sp_KonteynerTransfer
    @KonteynerID INT,
    @YeniBlokID  INT,
    @VincID      INT,
    @PersonelID  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Konteynerler WHERE KonteynerID = @KonteynerID AND Durum = N'Sahada')
    BEGIN
        RAISERROR(N'Konteyner sahada değil!', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM Konteynerler WHERE KonteynerID = @KonteynerID AND BlokID = @YeniBlokID)
    BEGIN
        RAISERROR(N'Konteyner zaten bu blokta!', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM Vincler WHERE VincID = @VincID AND VincTipi = 'RTG' AND Durum = N'Aktif')
    BEGIN
        RAISERROR(N'Transfer için aktif bir RTG vinci seçilmelidir!', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Konteyner_Hareketleri (KonteynerID, OperasyonID, BlokID, VincID, PersonelID, IslemTuru)
        VALUES (@KonteynerID, NULL, @YeniBlokID, @VincID, @PersonelID, N'Transfer');

        UPDATE Konteynerler
        SET BlokID = @YeniBlokID
        WHERE KonteynerID = @KonteynerID;

        COMMIT TRANSACTION;
        PRINT N'Konteyner transfer edildi.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @Hata NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@Hata, 16, 1);
    END CATCH
END
GO

-- Konteynerin kara yoluyla limandan cikisi
CREATE OR ALTER PROCEDURE sp_KonteynerCikis
    @KonteynerID INT,
    @VincID      INT,
    @PersonelID  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Konteynerler WHERE KonteynerID = @KonteynerID AND Durum = N'Sahada')
    BEGIN
        RAISERROR(N'Konteyner sahada değil!', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Konteyner_Hareketleri (KonteynerID, OperasyonID, BlokID, VincID, PersonelID, IslemTuru)
        VALUES (@KonteynerID, NULL, NULL, @VincID, @PersonelID, N'Çıkış');

        UPDATE Konteynerler
        SET Durum = N'Çıkış Yaptı', BlokID = NULL
        WHERE KonteynerID = @KonteynerID;

        COMMIT TRANSACTION;
        PRINT N'Konteyner limandan çıkış yaptı.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @Hata NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@Hata, 16, 1);
    END CATCH
END
GO

-- Bir konteynerin hareket gecmisini listeler
CREATE OR ALTER PROCEDURE sp_KonteynerGecmisi
    @KonteynerNo CHAR(11)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT IslemTarihi, IslemTuru, GemiAdi, BlokKodu, VincAdi, Personel
    FROM vw_HareketDetay
    WHERE KonteynerNo = @KonteynerNo
    ORDER BY IslemTarihi;
END
GO

-- Kullanim ornekleri:
-- SELECT dbo.fn_BlokDolulukYuzdesi(3);
-- SELECT KonteynerNo, dbo.fn_SahadaBeklemeGunu(KonteynerID) AS BeklemeGunu FROM Konteynerler WHERE Durum = N'Sahada';
-- SELECT * FROM dbo.fn_FirmaKonteynerleri(1);
-- EXEC sp_KonteynerGecmisi 'MSCU2000014';
-- EXEC sp_KonteynerTahliye @KonteynerID = 17, @OperasyonID = 27, @BlokID = 2, @VincID = 1, @PersonelID = 1;
-- EXEC sp_KonteynerTransfer @KonteynerID = 17, @YeniBlokID = 6, @VincID = 5, @PersonelID = 3;
-- EXEC sp_GemiAyrilis @OperasyonID = 27;
