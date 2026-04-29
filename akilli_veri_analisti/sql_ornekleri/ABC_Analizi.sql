
WITH UrunCirolari AS (
SELECT
    sth_stok_kod,
    SUM(
        CASE
            WHEN sth_tip = 0 AND sth_normal_iade = 1 AND sth_evraktip IN (3, 13) THEN -1 * sth_tutar
            ELSE sth_tutar
        END
    ) AS NetToplamCiro 
FROM
    STOK_HAREKETLERI
WHERE
    sth_tarih >= '20260101' AND sth_tarih <= '20260331'
    AND sth_tip in (0, 1)
    AND sth_cins = 1
    AND sth_evraktip IN (3, 13, 1, 4) 
GROUP BY
    sth_stok_kod
),


KümülatifAnaliz AS (
    SELECT
    dbo.fn_ReyonIsmi(s.sto_reyon_kodu) as Kategori1,
    dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod) as Kategori2,
    dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod) as Kategori3,
        UC.sth_stok_kod,
        S.sto_isim AS UrunIsmi, 
        UC.NetToplamCiro,
        
        SUM(UC.NetToplamCiro) OVER (ORDER BY UC.NetToplamCiro DESC) AS KümülatifCiro,
       
        SUM(UC.NetToplamCiro) OVER () AS GenelToplamCiro
    FROM 
        UrunCirolari AS UC
    LEFT JOIN
        STOKLAR AS S ON UC.sth_stok_kod = S.sto_kod
        where s.sto_isim not like 'ALISVERIS%%'
)


SELECT
    KA.Kategori1,
    KA.Kategori2,
    KA.Kategori3,
	KA.sth_stok_kod AS UrunKodu,
    KA.UrunIsmi,
    CAST(KA.NetToplamCiro AS DECIMAL(18, 2)) AS UrunCirosu,
    CAST(KA.KümülatifCiro AS DECIMAL(18, 2)) AS KümülatifCiro,
    
    CAST(KA.KümülatifCiro * 100.0 / KA.GenelToplamCiro AS DECIMAL(5, 2)) AS KümülatifYuzde,
   
    CASE
        WHEN (KA.KümülatifCiro * 100.0 / KA.GenelToplamCiro) <= 80.0 THEN 'A'
        WHEN (KA.KümülatifCiro * 100.0 / KA.GenelToplamCiro) <= 95.0 THEN 'B'
        ELSE 'C'
    END AS ABC_Sýnýfý
FROM
    KümülatifAnaliz AS KA
ORDER BY
    UrunCirosu DESC; 