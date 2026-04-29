DECLARE @BasTar DATE = @P0;
DECLARE @BitTar DATE = @P1;

-- CTE'lerin ilk kýsýmlarý ayný kalýyor.
;WITH Aylar AS (
    SELECT DATEADD(MONTH, -1, @BasTar) AS BasTar, EOMONTH(DATEADD(MONTH, -1, @BasTar)) AS BitTar, 0 AS Adim
    UNION ALL
    SELECT DATEADD(MONTH, -1, BasTar), EOMONTH(DATEADD(MONTH, -1, BasTar)), Adim + 1
    FROM Aylar WHERE Adim < 24 
),
StokBilgisi AS (
    SELECT sto_kod, sto_reyon_kodu, sto_altgrup_kod, sto_anagrup_kod, sto_sektor_kodu,sto_kategori_kodu
    FROM STOKLAR WITH (NOLOCK)
),
OrtFiyatCTE AS (
   SELECT 
    a.BasTar, sh1.sth_stok_kod AS Kod,
    SUM(CASE 
        -- Net Alýþ Miktarý
        WHEN sh1.sth_tip = 0 AND sh1.sth_cins = 0 AND sh1.sth_normal_iade = 0 AND sh1.sth_evraktip IN (3,13) THEN sh1.sth_miktar -- Alýþ
        WHEN sh1.sth_tip = 1 AND sh1.sth_cins = 0 AND sh1.sth_normal_iade = 1 AND sh1.sth_evraktip IN (3,13) THEN sh1.sth_miktar * -1 -- Alýþ Ýade
        ELSE 0 
    END) AS Net_Miktar,
    SUM(CASE 
        -- Net Alýþ Tutarý (Alýþlar ve Deðer Farklarý)
        WHEN sh1.sth_tip = 0 AND sh1.sth_cins = 0 AND sh1.sth_normal_iade = 0 AND sh1.sth_evraktip IN (3,13) THEN (sh1.sth_tutar - ISNULL(sh1.sth_iskonto1,0)-ISNULL(sh1.sth_iskonto2,0)-ISNULL(sh1.sth_iskonto3,0)-ISNULL(sh1.sth_iskonto4,0)-ISNULL(sh1.sth_iskonto5,0)) -- Alýþ
        WHEN sh1.sth_tip = 1 AND sh1.sth_cins = 0 AND sh1.sth_normal_iade = 1 AND sh1.sth_evraktip IN (3,13) THEN (sh1.sth_tutar - ISNULL(sh1.sth_iskonto1,0)-ISNULL(sh1.sth_iskonto2,0)-ISNULL(sh1.sth_iskonto3,0)-ISNULL(sh1.sth_iskonto4,0)-ISNULL(sh1.sth_iskonto5,0)) * -1 -- Alýþ Ýade
        -- GÜNCELLENDÝ: Deðer Farký için spesifik koþullar eklendi.
        WHEN sh1.sth_cins = 9 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 AND sh1.sth_evraktip IN (1,4) THEN sh1.sth_tutar * -1 -- Deðer Farký
        ELSE 0 
    END) AS Net_Tutar
    FROM Aylar a
    LEFT JOIN STOK_HAREKETLERI sh1 WITH (NOLOCK) ON sh1.sth_tarih BETWEEN a.BasTar AND a.BitTar AND sh1.sth_cins IN (0, 9)
    AND sh1.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}'
    GROUP BY a.BasTar, sh1.sth_stok_kod
),
DonemBasiMaliyeti AS (
    SELECT Kod, Ort_Maliyet
    FROM (
        SELECT Kod, CASE WHEN Net_Miktar <> 0 THEN Net_Tutar / Net_Miktar ELSE 0 END AS Ort_Maliyet,
            ROW_NUMBER() OVER (PARTITION BY Kod ORDER BY BasTar DESC) AS rn
        FROM OrtFiyatCTE WHERE Net_Miktar <> 0
    ) t WHERE rn = 1
),
DonemIciAlislar AS (
    SELECT
        sth_stok_kod AS Kod, sth_tarih AS Tarih,
        SUM(CASE 
            WHEN sh.sth_tip = 0 AND sh.sth_cins = 0 AND sh.sth_normal_iade = 0 AND sh.sth_evraktip IN (3,13) THEN sh.sth_miktar
            ELSE 0 
        END) AS NetAlisMiktar,
        SUM(CASE 
            WHEN sh.sth_tip = 0 AND sh.sth_cins = 0 AND sh.sth_normal_iade = 0 AND sh.sth_evraktip IN (3,13) THEN (sh.sth_tutar - ISNULL(sh.sth_iskonto1,0)-ISNULL(sh.sth_iskonto2,0)-ISNULL(sh.sth_iskonto3,0)-ISNULL(sh.sth_iskonto4,0)-ISNULL(sh.sth_iskonto5,0))
            -- GÜNCELLENDÝ: Deðer Farký için spesifik koþullar eklendi.
            WHEN sh.sth_cins = 9 AND sh.sth_tip = 1 AND sh.sth_normal_iade = 1 AND sh.sth_evraktip IN (1,4) THEN sh.sth_tutar * -1
            ELSE 0 
        END) AS NetAlisTutar
    FROM STOK_HAREKETLERI sh WITH (NOLOCK)
    WHERE sh.sth_tarih BETWEEN @BasTar AND @BitTar AND sh.sth_cins IN (0, 9)
    AND sh.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}'
    GROUP BY sh.sth_stok_kod, sh.sth_tarih
    HAVING SUM(CASE WHEN sh.sth_tip = 0 AND sh.sth_cins = 0 AND sh.sth_normal_iade = 0 AND sh.sth_evraktip IN (3,13) THEN sh.sth_miktar ELSE 0 END) <> 0
),
MaliyetZamanAraliklari AS (
    SELECT 
        Kod, BirimMaliyet, Tarih AS BaslangicTarihi,
        LEAD(DATEADD(DAY, -1, Tarih), 1, @BitTar) OVER (PARTITION BY Kod ORDER BY Tarih) AS BitisTarihi
    FROM (
        SELECT Kod, Ort_Maliyet AS BirimMaliyet, @BasTar AS Tarih FROM DonemBasiMaliyeti
        UNION ALL
        SELECT Kod, CASE WHEN NetAlisMiktar <> 0 THEN NetAlisTutar / NetAlisMiktar ELSE 0 END, Tarih FROM DonemIciAlislar
    ) c
),
GunlukSatislar AS (
    SELECT
       CASE 
           WHEN sh.sth_cikis_depo_no=101 THEN 'ATAEVLER' WHEN sh.sth_cikis_depo_no=102 THEN 'ERIKLI'
           WHEN sh.sth_cikis_depo_no=103 THEN 'KUTAHYA' WHEN sh.sth_cikis_depo_no=104 THEN 'IHSANIYE'
			WHEN sh.sth_cikis_depo_no=105 THEN 'ÝNEGÖL'
           ELSE 'Diðer' 
       END AS Magaza,
       sh.sth_tarih as Tarih, sh.sth_stok_kod AS StokKodu,
       SUM(CASE WHEN sh.sth_tip = 1 AND sh.sth_normal_iade = 0 THEN sh.sth_miktar WHEN sh.sth_tip = 0 AND sh.sth_normal_iade = 1 THEN sh.sth_miktar * -1 ELSE 0 END) AS SatisMiktar,
       SUM(CASE WHEN sh.sth_tip = 1 AND sh.sth_normal_iade = 0 THEN (sh.sth_tutar - (ISNULL(sh.sth_iskonto1,0)+ISNULL(sh.sth_iskonto2,0)+ISNULL(sh.sth_iskonto3,0)+ISNULL(sh.sth_iskonto4,0)+ISNULL(sh.sth_iskonto5,0)+ISNULL(sh.sth_iskonto6,0))) WHEN sh.sth_tip = 0 AND sh.sth_normal_iade = 1 THEN (sh.sth_tutar - (ISNULL(sh.sth_iskonto1,0)+ISNULL(sh.sth_iskonto2,0)+ISNULL(sh.sth_iskonto3,0)+ISNULL(sh.sth_iskonto4,0)+ISNULL(sh.sth_iskonto5,0)+ISNULL(sh.sth_iskonto6,0))) * -1 ELSE 0 END) AS NetTutar
    FROM STOK_HAREKETLERI sh WITH (NOLOCK)
    WHERE sh.sth_tarih BETWEEN @BasTar AND @BitTar AND sh.sth_tip IN (0, 1) AND ((sh.sth_cins = 1) OR (sh.sth_cins = 0 AND sh.sth_evraktip IN (1, 4)))
    AND sh.sth_cikis_depo_no IN (101,102,103,104,105) AND sh.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}'
    GROUP BY sh.sth_cikis_depo_no, sh.sth_tarih, sh.sth_stok_kod
),
GenelOrtalamaMaliyet AS (
    -- 1. Bu ay ÝÇÝNDE ALIÞI OLAN ürünler için aðýrlýklý ortalama maliyet hesaplanýr.
    SELECT
        gs.StokKodu,
        CASE 
            WHEN SUM(gs.SatisMiktar) <> 0 THEN SUM(gs.SatisMiktar * mza.BirimMaliyet) / SUM(gs.SatisMiktar)
            ELSE 0 
        END AS MerkeziMaliyet
    FROM GunlukSatislar gs
    JOIN MaliyetZamanAraliklari mza ON gs.StokKodu = mza.Kod AND gs.Tarih BETWEEN mza.BaslangicTarihi AND mza.BitisTarihi
    WHERE EXISTS (SELECT 1 FROM DonemIciAlislar dia WHERE dia.Kod = gs.StokKodu)
    GROUP BY gs.StokKodu

    UNION ALL

    -- 2. Bu ay ÝÇÝNDE ALIÞI OLMAYAN ürünler için doðrudan dönem baþý (geçmiþ ay) maliyeti alýnýr.
    SELECT
        dbm.Kod AS StokKodu,
        dbm.Ort_Maliyet AS MerkeziMaliyet
    FROM DonemBasiMaliyeti dbm
    WHERE NOT EXISTS (SELECT 1 FROM DonemIciAlislar dia WHERE dia.Kod = dbm.Kod) 
      AND EXISTS (SELECT 1 FROM GunlukSatislar gs WHERE gs.StokKodu = dbm.Kod) 
)
-- FINAL SELECT: Rapor maðaza bazýnda gruplanýr, ancak maliyet sütunu bir önceki adýmdan gelen merkezi maliyeti kullanýr.
SELECT
    gs.Magaza,
    dbo.fn_ReyonIsmi(k.sto_reyon_kodu) AS Kategori1,
    dbo.fn_AnaGrupIsmi(k.sto_anagrup_kod) as Kategori2,
    dbo.fn_AltGrupIsmi(k.sto_anagrup_kod,k.sto_altgrup_kod) AS Kategori3,
    dbo.fn_SektorIsmi(k.sto_sektor_kodu) as Kategori4,
    k.sto_altgrup_kod,
    k.sto_kategori_kodu,
    gs.StokKodu,
    dbo.fn_StokIsmi(gs.StokKodu) AS StokAdi,
    ROUND(SUM(gs.SatisMiktar), 2) AS Miktar,
    ROUND(SUM(gs.NetTutar), 2) AS Ciro,
    ROUND(CASE WHEN SUM(gs.SatisMiktar) = 0 THEN 0 ELSE SUM(gs.NetTutar) / SUM(gs.SatisMiktar) END, 2) AS Ort_BirimFiyat,
    ROUND(SUM(gs.SatisMiktar * mza.BirimMaliyet), 2) AS SMM,
    ROUND(SUM(gs.NetTutar) - SUM(gs.SatisMiktar * mza.BirimMaliyet), 2) AS Karlilik,
    ROUND(CASE WHEN SUM(gs.NetTutar) <= 0 THEN 0 ELSE ((SUM(gs.NetTutar) - SUM(gs.SatisMiktar * mza.BirimMaliyet)) / SUM(gs.NetTutar)) * 100 END, 2) AS Yuzde,
    ROUND(gom.MerkeziMaliyet, 2) AS Maliyet
FROM GunlukSatislar gs
JOIN MaliyetZamanAraliklari mza ON gs.StokKodu = mza.Kod AND gs.Tarih BETWEEN mza.BaslangicTarihi AND mza.BitisTarihi
LEFT JOIN GenelOrtalamaMaliyet gom ON gs.StokKodu = gom.StokKodu
LEFT JOIN StokBilgisi k ON k.sto_kod = gs.StokKodu
GROUP BY 
    gs.Magaza, k.sto_reyon_kodu, k.sto_anagrup_kod, k.sto_altgrup_kod, k.sto_sektor_kodu, gs.StokKodu, gom.MerkeziMaliyet,k.sto_kategori_kodu
HAVING SUM(gs.SatisMiktar) <> 0
ORDER BY 
    gs.Magaza, dbo.fn_ReyonIsmi(k.sto_reyon_kodu), dbo.fn_AnaGrupIsmi(k.sto_anagrup_kod), dbo.fn_AltGrupIsmi(k.sto_anagrup_kod,k.sto_altgrup_kod), gs.StokKodu
OPTION (MAXRECURSION 0);

