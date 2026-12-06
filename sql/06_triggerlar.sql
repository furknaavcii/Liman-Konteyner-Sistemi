/* =========================================================
   LIMAN KONTEYNER OPERASYON SISTEMI
   06 - Triggerlar
   ========================================================= */

USE LimanKonteynerDB;
GO

/* 1) Konteynerin blogu degisince blok doluluklarini otomatik guncelle.
      Kapasite asilirsa islem geri alinir. */
CREATE OR ALTER TRIGGER trg_Konteyner_BlokDoluluk
ON Konteynerler
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- etkilenen bloklar: eski blok (deleted) ve yeni blok (inserted)
    UPDATE b
    SET DoluKapasite = (SELECT COUNT(*) FROM Konteynerler k WHERE k.BlokID = b.BlokID)
    FROM Saha_Bloklari b
    WHERE b.BlokID IN (SELECT BlokID FROM inserted WHERE BlokID IS NOT NULL
                       UNION
                       SELECT BlokID FROM deleted  WHERE BlokID IS NOT NULL);
END
GO
-- Not: DoluKapasite > Kapasite olursa CK_Bloklar_Doluluk kisiti hata verir
-- ve tum islem (konteyner guncellemesi dahil) geri alinir.

/* 2) Gemi yanasinca / ayrilinca rihtim durumunu otomatik guncelle.
      Ayni rihtima ayni anda iki gemi yanasamaz. */
CREATE OR ALTER TRIGGER trg_Operasyon_RihtimDurum
ON Gemi_Operasyonlari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- bir rihtimda birden fazla aktif operasyon olamaz
    IF EXISTS (SELECT RihtimID
               FROM Gemi_Operasyonlari
               WHERE AyrilisZamani IS NULL
               GROUP BY RihtimID
               HAVING COUNT(*) > 1)
    BEGIN
        RAISERROR(N'Bu rıhtımda zaten bir gemi var!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END

    UPDATE r
    SET Durum = CASE WHEN EXISTS (SELECT 1 FROM Gemi_Operasyonlari o
                                  WHERE o.RihtimID = r.RihtimID AND o.AyrilisZamani IS NULL)
                     THEN N'Dolu' ELSE N'Müsait' END
    FROM Rihtimlar r
    WHERE r.Durum <> N'Bakımda'
      AND r.RihtimID IN (SELECT RihtimID FROM inserted UNION SELECT RihtimID FROM deleted);
END
GO

/* 3) Silinen konteynerleri log tablosuna kaydet */
CREATE OR ALTER TRIGGER trg_Konteyner_SilmeLog
ON Konteynerler
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO Konteyner_Silme_Log (KonteynerID, KonteynerNo)
    SELECT KonteynerID, KonteynerNo FROM deleted;
END
GO

/* 4) Hareket kayitlari silinemez/degistirilemez (gecmis korunur) */
CREATE OR ALTER TRIGGER trg_Hareket_Koruma
ON Konteyner_Hareketleri
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    RAISERROR(N'Hareket kayıtları değiştirilemez veya silinemez!', 16, 1);
END
GO

-- Test ornekleri:
-- 1) Konteyner 17'yi tahliye et, B1 blogunun DoluKapasite degeri 1 artmali:
--    SELECT * FROM Saha_Bloklari WHERE BlokID = 3;
--    EXEC sp_KonteynerTahliye 17, 27, 3, 1, 1;
--    SELECT * FROM Saha_Bloklari WHERE BlokID = 3;
-- 2) Dolu rihtima gemi yanastirmayi dene (hata vermeli):
--    INSERT INTO Gemi_Operasyonlari (GemiID, RihtimID, YanasmaZamani) VALUES (3, 1, GETDATE());
-- 3) Hareket silmeyi dene (hata vermeli):
--    DELETE FROM Konteyner_Hareketleri WHERE HareketID = 1;
