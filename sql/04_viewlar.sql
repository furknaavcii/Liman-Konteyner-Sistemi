/* =========================================================
   LIMAN KONTEYNER OPERASYON SISTEMI
   04 - Viewlar (Gorunumler)
   ========================================================= */

USE LimanKonteynerDB;
GO

-- Sahadaki konteynerler: hangi blokta, hangi firmaya ait
CREATE OR ALTER VIEW vw_SahadakiKonteynerler AS
SELECT k.KonteynerID, k.KonteynerNo, k.Tip, k.Agirlik,
       f.FirmaAdi, b.BlokKodu, b.BlokTipi
FROM Konteynerler k
INNER JOIN Firmalar f      ON k.FirmaID = f.FirmaID
INNER JOIN Saha_Bloklari b ON k.BlokID = b.BlokID
WHERE k.Durum = N'Sahada';
GO

-- Bloklarin doluluk durumu
CREATE OR ALTER VIEW vw_BlokDoluluk AS
SELECT BlokID, BlokKodu, BlokTipi, Kapasite, DoluKapasite,
       Kapasite - DoluKapasite AS BosYer,
       CAST(DoluKapasite * 100.0 / Kapasite AS DECIMAL(5,2)) AS DolulukYuzdesi
FROM Saha_Bloklari;
GO

-- Su anda limanda olan gemiler
CREATE OR ALTER VIEW vw_AktifGemiOperasyonlari AS
SELECT o.OperasyonID, g.GemiAdi, g.IMONo, f.FirmaAdi AS Armator,
       r.RihtimAdi, o.YanasmaZamani,
       DATEDIFF(HOUR, o.YanasmaZamani, GETDATE()) AS LimandaGecenSaat
FROM Gemi_Operasyonlari o
INNER JOIN Gemiler g   ON o.GemiID = g.GemiID
INNER JOIN Firmalar f  ON g.FirmaID = f.FirmaID
INNER JOIN Rihtimlar r ON o.RihtimID = r.RihtimID
WHERE o.AyrilisZamani IS NULL;
GO

-- Tum hareketlerin okunabilir hali
CREATE OR ALTER VIEW vw_HareketDetay AS
SELECT h.HareketID, h.IslemTarihi, h.IslemTuru,
       k.KonteynerNo, g.GemiAdi, b.BlokKodu, v.VincAdi,
       p.Ad + ' ' + p.Soyad AS Personel
FROM Konteyner_Hareketleri h
INNER JOIN Konteynerler k        ON h.KonteynerID = k.KonteynerID
LEFT JOIN Gemi_Operasyonlari o   ON h.OperasyonID = o.OperasyonID
LEFT JOIN Gemiler g              ON o.GemiID = g.GemiID
LEFT JOIN Saha_Bloklari b        ON h.BlokID = b.BlokID
INNER JOIN Vincler v             ON h.VincID = v.VincID
INNER JOIN Personeller p         ON h.PersonelID = p.PersonelID;
GO

-- Firma bazinda konteyner ozeti
CREATE OR ALTER VIEW vw_FirmaKonteynerOzet AS
SELECT f.FirmaID, f.FirmaAdi, f.FirmaTuru,
       COUNT(k.KonteynerID) AS ToplamKonteyner,
       SUM(CASE WHEN k.Durum = N'Sahada' THEN 1 ELSE 0 END) AS Sahada,
       SUM(CASE WHEN k.Durum = N'Gemide' THEN 1 ELSE 0 END) AS Gemide,
       SUM(CASE WHEN k.Durum = N'Çıkış Yaptı' THEN 1 ELSE 0 END) AS CikisYapan
FROM Firmalar f
LEFT JOIN Konteynerler k ON f.FirmaID = k.FirmaID
GROUP BY f.FirmaID, f.FirmaAdi, f.FirmaTuru;
GO

-- Kullanim ornekleri:
-- SELECT * FROM vw_SahadakiKonteynerler;
-- SELECT * FROM vw_BlokDoluluk ORDER BY DolulukYuzdesi DESC;
-- SELECT * FROM vw_AktifGemiOperasyonlari;
-- SELECT * FROM vw_HareketDetay ORDER BY IslemTarihi;
-- SELECT * FROM vw_FirmaKonteynerOzet;
