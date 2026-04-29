-- CTE 1: Fatura hareketleri toplamlarý
WITH FaturaGirisleri AS (
    SELECT 
       sth.sth_stok_kod,
       sth.sth_cari_kodu,
       SUM(sth.sth_miktar) AS sth_miktar,
       SUM(sth.sth_maliyet_ana) AS sth_maliyet_ana,
       CONVERT(DECIMAL(18,2), (SUM(sth.sth_maliyet_ana) / NULLIF(SUM(sth.sth_miktar),0))) AS Fatura_Net_Fiyat,
       sth.sth_evrakno_seri AS Evrak_Seri,
       sth.sth_evrakno_sira AS Evrak_Sira,
       MAX(sth.sth_tarih) AS sth_tarih
    FROM dbo.STOK_HAREKETLERI_FULL_VIEW_WITH_INDEX_02 sth WITH (NOLOCK)
    WHERE sth.sth_cins = 0 
      AND sth.sth_normal_iade = 0
      AND sth.sth_fat_uid > '00000000-0000-0000-0000-000000000000'
    GROUP BY 
       sth.sth_stok_kod,
       sth.sth_cari_kodu,
       sth.sth_evrakno_seri,
       sth.sth_evrakno_sira
),

-- CTE 2: SAÞ fiyatlarý (stok + cari + tarih bazlý, en güncel)
SasFiyatlari AS (
    SELECT 
        sas.sas_stok_kod,
        sas.sas_cari_kod,
        sas.sas_basla_tarih,
        sas.sas_satis_fiyat
    FROM SATINALMA_SARTLARI sas
),

-- CTE 3: Fiyat farklarý (toplam)
FiyatFarklari AS (
    SELECT
        sth.sth_stok_kod,
        sth.sth_fiyfark_esas_evrak_seri AS Evrak_Seri,
        sth.sth_fiyfark_esas_evrak_sira AS Evrak_Sira,
        SUM(sth.sth_maliyet_ana) AS Fiyat_Farki_Tutari
    FROM dbo.STOK_HAREKETLERI_FULL_VIEW_WITH_INDEX_02 sth WITH (NOLOCK)
    WHERE sth.sth_cins = 9
      AND sth.sth_normal_iade = 1
    GROUP BY sth.sth_stok_kod, sth.sth_fiyfark_esas_evrak_seri, sth.sth_fiyfark_esas_evrak_sira
)

SELECT 
    CONVERT(VARCHAR(10), fg.sth_tarih, 104) AS [Ýþlem Tarihi],
    fg.sth_stok_kod AS [Stok Kodu],
    s.sto_isim AS [Stok Ýsmi],
    fg.sth_cari_kodu AS [Cari Kodu],
    c.cari_unvan1 AS [Cari Adý],
    fg.Evrak_Seri + '-' + CONVERT(VARCHAR, fg.Evrak_Sira) AS [Fatura Evrak No],
    fg.sth_miktar AS [Fatura Miktarý],
    
 
    ROUND(sas.sas_satis_fiyat,2) AS [SAÞ Net Fiyatý],
    ROUND(fg.Fatura_Net_Fiyat,2) AS [Fatura Net Fiyatý],
    ROUND(sas.sas_satis_fiyat - fg.Fatura_Net_Fiyat,2) AS [Birim Fiyat Farký],
    ROUND((fg.Fatura_Net_Fiyat - sas.sas_satis_fiyat) * fg.sth_miktar,2) AS [Hesaplanan Fiyat Farký],
    

    ROUND(ff.Fiyat_Farki_Tutari,2) AS [Kesilen Fiyat Farký],
    ROUND((fg.Fatura_Net_Fiyat - sas.sas_satis_fiyat) * fg.sth_miktar - ff.Fiyat_Farki_Tutari,2) AS FARK,
    
    CASE 
        WHEN sas.sas_satis_fiyat > fg.Fatura_Net_Fiyat THEN 'Saþ Hatalý Olabilir'
        WHEN ff.Fiyat_Farki_Tutari IS NULL THEN 'Kesilmemiþ'
        WHEN ABS(ff.Fiyat_Farki_Tutari - ((fg.Fatura_Net_Fiyat - sas.sas_satis_fiyat) * fg.sth_miktar)) < 50 THEN 'Fatura Kesilmiþ'
        ELSE 'Fiyat Farký Tutarý Uyuþmuyor'
    END AS [Fiyat Farký Durumu]

FROM FaturaGirisleri fg

JOIN STOKLAR s ON s.sto_kod = fg.sth_stok_kod
JOIN CARI_HESAPLAR  c ON c.cari_kod = fg.sth_cari_kodu


OUTER APPLY (
    SELECT TOP 1 sasf.sas_satis_fiyat
    FROM SasFiyatlari sasf
    WHERE sasf.sas_stok_kod = fg.sth_stok_kod
      AND sasf.sas_cari_kod = fg.sth_cari_kodu
      AND sasf.sas_basla_tarih <= fg.sth_tarih
    ORDER BY sasf.sas_basla_tarih DESC
) sas


LEFT JOIN FiyatFarklari ff 
    ON ff.sth_stok_kod = fg.sth_stok_kod
   AND ff.Evrak_Seri = fg.Evrak_Seri
   AND ff.Evrak_Sira = fg.Evrak_Sira

WHERE s.sto_isim NOT LIKE '%PALET%'
  AND ((sas.sas_satis_fiyat - fg.Fatura_Net_Fiyat) * fg.sth_miktar) <> 0
ORDER BY fg.sth_tarih DESC;





--WITH FaturaGirisleri AS (
--    SELECT 
--       MAX(sth.sth_tarih) AS sth_tarih,  -- Son tarihi alýyoruz
--       sth.sth_stok_kod,
--       sth.sth_cari_kodu,
--       SUM(sth.sth_miktar) AS sth_miktar,
--       SUM(sth.sth_maliyet_ana) AS sth_maliyet_ana,
--       CONVERT(DECIMAL(18,2), (SUM(sth.sth_maliyet_ana) / NULLIF(SUM(sth.sth_miktar), 0))) AS Fatura_Net_Fiyat,
--       sth.sth_evrakno_seri AS Evrak_Seri,
--       sth.sth_evrakno_sira AS Evrak_Sira,
--       sth.sth_fiyfark_esas_evrak_seri,
--       sth.sth_fiyfark_esas_evrak_sira,
--       ROW_NUMBER() OVER (
--         PARTITION BY sth.sth_evrakno_seri, sth.sth_evrakno_sira 
--         ORDER BY MAX(sth.sth_tarih) DESC
--       ) AS rn
--    FROM dbo.STOK_HAREKETLERI_FULL_VIEW_WITH_INDEX_02 sth WITH (NOLOCK)
--    WHERE sth.sth_cins = 0 
--      AND sth.sth_normal_iade = 0   -- Fatura iþlemlerinde normal iade = 0 olmalý
--      AND sth.sth_fat_uid > '00000000-0000-0000-0000-000000000000'
--    GROUP BY 
--       sth.sth_stok_kod,
--       sth.sth_cari_kodu,
--       sth.sth_evrakno_seri,
--       sth.sth_evrakno_sira,
--       sth.sth_fiyfark_esas_evrak_seri,
--       sth.sth_fiyfark_esas_evrak_sira
--)

--SELECT 
--    CONVERT(VARCHAR(MAX),fg.sth_tarih,104) AS [Ýþlem Tarihi],
--    fg.sth_stok_kod AS [Stok Kodu],
--    dbo.fn_StokIsmi(fg.sth_stok_kod) AS [Stok Ýsmi],
--    fg.sth_cari_kodu AS [Cari Kodu],
--    dbo.fn_CarininIsminiBul(NULL, fg.sth_cari_kodu) AS [Cari Adý],
--    fg.Evrak_Seri + '-' + CONVERT(VARCHAR, fg.Evrak_Sira) AS [Fatura Evrak No],
--    fg.sth_miktar AS [Fatura Miktarý],
    
--    -- Ýþlem tarihine göre geçerli SAÞ fiyatý (Cari eþleþmeli):
--    ROUND(CONVERT(DECIMAL(18,2), sas.sas_satis_fiyat),2) AS [SAÞ Net Fiyatý],
--    ROUND(fg.Fatura_Net_Fiyat,2) AS [Fatura Net Fiyatý],
--    ROUND(CONVERT(DECIMAL(18,2), (sas.sas_satis_fiyat - fg.Fatura_Net_Fiyat)),2) AS [Birim Fiyat Farký],
--    ROUND(CONVERT(DECIMAL(18,2), ((fg.Fatura_Net_Fiyat - sas.sas_satis_fiyat) * fg.sth_miktar)),2) AS [Hesaplanan Fiyat Farký],
    
--    -- Ýlgili fiyat farký hareketi:
--    CONVERT(DECIMAL(18,2), ff.Fiyat_Farki_Tutari) AS [Kesilen Fiyat Farký],
--    (ROUND(CONVERT(DECIMAL(18,2), ((fg.Fatura_Net_Fiyat - sas.sas_satis_fiyat) * fg.sth_miktar)),2) 
--     - CONVERT(DECIMAL(18,2), ff.Fiyat_Farki_Tutari)) AS FARK,
--    CASE 
--        WHEN (sas.sas_satis_fiyat > fg.Fatura_Net_Fiyat) THEN 'Saþ Hatalý Olabilir'
--        WHEN ff.Fiyat_Farki_Tutari IS NULL THEN 'Kesilmemiþ'
--        WHEN ABS(ff.Fiyat_Farki_Tutari - ((fg.Fatura_Net_Fiyat - sas.sas_satis_fiyat) * fg.sth_miktar)) < 50 
--             THEN 'Fatura Kesilmiþ'
--        ELSE 'Fiyat Farký Tutarý Uyuþmuyor'
--    END AS [Fiyat Farký Durumu]
    
--FROM FaturaGirisleri fg
--    OUTER APPLY (
--       SELECT TOP 1 sas.sas_satis_fiyat
--       FROM SATINALMA_SARTLARI sas
--       WHERE sas.sas_stok_kod = fg.sth_stok_kod
--         AND sas.sas_basla_tarih <= fg.sth_tarih
--         AND sas.sas_cari_kod = fg.sth_cari_kodu
--       ORDER BY sas.sas_basla_tarih DESC
--    ) sas
--    OUTER APPLY (
--   SELECT 
--         SUM(sth.sth_maliyet_ana) AS Fiyat_Farki_Tutari
--   FROM dbo.STOK_HAREKETLERI_FULL_VIEW_WITH_INDEX_02 sth WITH (NOLOCK)
--   WHERE sth.sth_stok_kod = fg.sth_stok_kod 
--     AND sth.sth_cins = 9
--     AND sth.sth_normal_iade = 1
--     AND sth.sth_fiyfark_esas_evrak_seri = fg.Evrak_Seri
--     AND sth.sth_fiyfark_esas_evrak_sira = fg.Evrak_Sira
--) ff
--WHERE fg.rn = 1 
--  AND dbo.fn_StokIsmi(fg.sth_stok_kod) NOT LIKE '%PALET%'
--  AND CONVERT(DECIMAL(18,2), ((sas.sas_satis_fiyat - fg.Fatura_Net_Fiyat) * fg.sth_miktar)) <> 0
--ORDER BY fg.sth_tarih DESC;
