/* =========================================================
   LIMAN KONTEYNER OPERASYON SISTEMI
   03 - Sorgular
   ========================================================= */

USE LimanKonteynerDB;
GO

-- 1) Tum konteynerleri firma adlariyla listele (INNER JOIN)
SELECT k.KonteynerNo, k.Tip, k.Agirlik, f.FirmaAdi, k.Durum
FROM Konteynerler k
INNER JOIN Firmalar f ON k.FirmaID = f.FirmaID
ORDER BY f.FirmaAdi;

-- 2) Sahadaki konteynerler ve bulunduklari bloklar
SELECT k.KonteynerNo, k.Tip, b.BlokKodu, b.BlokTipi
FROM Konteynerler k
INNER JOIN Saha_Bloklari b ON k.BlokID = b.BlokID
WHERE k.Durum = N'Sahada'
ORDER BY b.BlokKodu;

-- 3) Su anda limanda bulunan (ayrilmamis) gemiler ve rihtimlari
SELECT g.GemiAdi, g.Bayrak, r.RihtimAdi, o.YanasmaZamani
FROM Gemi_Operasyonlari o
INNER JOIN Gemiler g   ON o.GemiID = g.GemiID
INNER JOIN Rihtimlar r ON o.RihtimID = r.RihtimID
WHERE o.AyrilisZamani IS NULL;

-- 4) Her firmanin kac konteyneri var ve toplam agirligi (GROUP BY)
SELECT f.FirmaAdi,
       COUNT(k.KonteynerID) AS KonteynerSayisi,
       ISNULL(SUM(k.Agirlik), 0) AS ToplamAgirlik
FROM Firmalar f
LEFT JOIN Konteynerler k ON f.FirmaID = k.FirmaID
GROUP BY f.FirmaAdi
ORDER BY KonteynerSayisi DESC;

-- 5) Konteyner tiplerine gore ortalama agirlik
SELECT Tip, COUNT(*) AS Adet, AVG(Agirlik) AS OrtalamaAgirlik, MAX(Agirlik) AS EnAgir
FROM Konteynerler
GROUP BY Tip;

-- 6) Blok doluluk oranlari (yuzde)
SELECT BlokKodu, BlokTipi, Kapasite, DoluKapasite,
       CAST(DoluKapasite * 100.0 / Kapasite AS DECIMAL(5,2)) AS DolulukYuzdesi
FROM Saha_Bloklari
ORDER BY DolulukYuzdesi DESC;

-- 7) 2'den fazla hareket kaydi olan konteynerler (HAVING)
SELECT k.KonteynerNo, COUNT(h.HareketID) AS HareketSayisi
FROM Konteynerler k
INNER JOIN Konteyner_Hareketleri h ON k.KonteynerID = h.KonteynerID
GROUP BY k.KonteynerNo
HAVING COUNT(h.HareketID) >= 2;

-- 8) Hic hareket kaydi olmayan konteynerler (NOT EXISTS - alt sorgu)
SELECT k.KonteynerNo, k.Durum
FROM Konteynerler k
WHERE NOT EXISTS (SELECT 1 FROM Konteyner_Hareketleri h WHERE h.KonteynerID = k.KonteynerID);

-- 9) Ortalama agirligin uzerindeki konteynerler (alt sorgu)
SELECT KonteynerNo, Tip, Agirlik
FROM Konteynerler
WHERE Agirlik > (SELECT AVG(Agirlik) FROM Konteynerler)
ORDER BY Agirlik DESC;

-- 10) Her personelin yaptigi islem sayisi
SELECT p.Ad + ' ' + p.Soyad AS Personel, p.Gorev, COUNT(h.HareketID) AS IslemSayisi
FROM Personeller p
LEFT JOIN Konteyner_Hareketleri h ON p.PersonelID = h.PersonelID
GROUP BY p.Ad, p.Soyad, p.Gorev
ORDER BY IslemSayisi DESC;

-- 11) Vinclerin kullanim sayilari
SELECT v.VincAdi, v.VincTipi, v.Durum, COUNT(h.HareketID) AS KullanimSayisi
FROM Vincler v
LEFT JOIN Konteyner_Hareketleri h ON v.VincID = h.VincID
GROUP BY v.VincAdi, v.VincTipi, v.Durum;

-- 12) Gemi operasyon sureleri (saat) - tamamlanan operasyonlar
SELECT g.GemiAdi, r.RihtimAdi, o.YanasmaZamani, o.AyrilisZamani,
       DATEDIFF(HOUR, o.YanasmaZamani, o.AyrilisZamani) AS SureSaat
FROM Gemi_Operasyonlari o
INNER JOIN Gemiler g   ON o.GemiID = g.GemiID
INNER JOIN Rihtimlar r ON o.RihtimID = r.RihtimID
WHERE o.AyrilisZamani IS NOT NULL
ORDER BY SureSaat DESC;

-- 13) Her operasyonda kac konteyner tahliye / yukleme yapildi
SELECT o.OperasyonID, g.GemiAdi,
       SUM(CASE WHEN h.IslemTuru = N'Tahliye' THEN 1 ELSE 0 END) AS Tahliye,
       SUM(CASE WHEN h.IslemTuru = N'Yükleme' THEN 1 ELSE 0 END) AS Yukleme
FROM Gemi_Operasyonlari o
INNER JOIN Gemiler g ON o.GemiID = g.GemiID
LEFT JOIN Konteyner_Hareketleri h ON o.OperasyonID = h.OperasyonID
GROUP BY o.OperasyonID, g.GemiAdi
ORDER BY o.OperasyonID;

-- 14) Bir konteynerin tum hareket gecmisi (ornek: MSCU2000014)
SELECT h.IslemTarihi, h.IslemTuru, b.BlokKodu, v.VincAdi,
       p.Ad + ' ' + p.Soyad AS Personel
FROM Konteyner_Hareketleri h
INNER JOIN Konteynerler k     ON h.KonteynerID = k.KonteynerID
LEFT JOIN Saha_Bloklari b     ON h.BlokID = b.BlokID
INNER JOIN Vincler v          ON h.VincID = v.VincID
INNER JOIN Personeller p      ON h.PersonelID = p.PersonelID
WHERE k.KonteynerNo = 'MSCU2000014'
ORDER BY h.IslemTarihi;

-- 15) Limana en cok gelen gemi(ler)
SELECT g.GemiAdi, COUNT(*) AS GelisSayisi
FROM Gemi_Operasyonlari o
INNER JOIN Gemiler g ON o.GemiID = g.GemiID
GROUP BY g.GemiAdi
HAVING COUNT(*) = (SELECT MAX(Sayi) FROM (SELECT COUNT(*) AS Sayi FROM Gemi_Operasyonlari GROUP BY GemiID) t);

-- 16) Musait rihtimlar
SELECT RihtimAdi, UzunlukMetre FROM Rihtimlar WHERE Durum = N'Müsait';

-- 17) Kasim 2026'da yapilan islemlerin turlere gore sayisi
SELECT IslemTuru, COUNT(*) AS Adet
FROM Konteyner_Hareketleri
WHERE IslemTarihi >= '2026-11-01' AND IslemTarihi < '2026-12-01'
GROUP BY IslemTuru;
