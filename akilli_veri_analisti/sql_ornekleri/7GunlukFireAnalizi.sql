WITH Fire AS (
    SELECT 
        sth_stok_kod,
        sth_cikis_depo_no,
		sth_giris_depo_no,
        SUM(sth_miktar) AS toplam_fire
    FROM STOK_HAREKETLERI 
    WHERE sth_cins = 4 
      AND sth_tip = 1 
      AND sth_evraktip = 0
      AND sth_tarih >= DATEADD(day, -7, GETDATE())
    GROUP BY sth_stok_kod, sth_cikis_depo_no,sth_giris_depo_no
),

Satislar AS (
    SELECT 
        sth_stok_kod,
        sth_cikis_depo_no,
        SUM(sth_miktar) AS toplam_satis
    FROM STOK_HAREKETLERI 
    WHERE sth_cins = 1 
      AND sth_tip in( 1 ,2)
      AND sth_evraktip IN (1, 4,2)
      AND sth_tarih >= DATEADD(day, -7, GETDATE())
    GROUP BY sth_stok_kod, sth_cikis_depo_no
),

Alislar AS(
SELECT 
        sth_stok_kod,
        sth_giris_depo_no,
        SUM(sth_miktar) AS toplam_alis
    FROM STOK_HAREKETLERI 
    WHERE sth_cins = 0 
      AND sth_tip in ( 0 ,2)
      AND sth_evraktip IN (3,13,2)
      AND sth_tarih >= DATEADD(day, -7, GETDATE())
    GROUP BY sth_stok_kod, sth_giris_depo_no
)

SELECT 
    dbo.fn_DepoIsmi(f.sth_cikis_depo_no) AS DEPO,
	dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod) as KATEGORI1,
	dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod) as KATEGORI2,
    s.sto_kod AS KOD,
    s.sto_isim AS STOK_ADI,
	--dbo.fn_DepodakiMiktar(f.sth_stok_kod,f.sth_giris_depo_no,getdate()-7) as DEVIR_STOK,
	ISNULL(al.toplam_alis, 0) AS ALIS,
	 ISNULL(sa.toplam_satis, 0) AS SATIS,
    f.toplam_fire AS FIRE,
   dbo.fn_DepodakiMiktar(f.sth_stok_kod,f.sth_cikis_depo_no,getdate()) as DEPO_STOK,
   ROUND(CASE 
        WHEN ISNULL(al.toplam_alis, 0) > 0 
        THEN (f.toplam_fire / al.toplam_alis) * 100 
        ELSE NULL 
    END,2) AS [ALISA GORE FIRE_ORANI%],
    ROUND(CASE 
        WHEN ISNULL(sa.toplam_satis, 0) > 0 
        THEN (f.toplam_fire / sa.toplam_satis) * 100 
        ELSE NULL 
    END,2) AS [SATISA GORE FIRE_ORANI%]
	  --ROUND(CASE 
   --     WHEN ISNULL(sa.toplam_satis, 0) > 0 and ISNULL (al.toplam_alis,0)>0 
   --     THEN (f.toplam_fire / (al.toplam_alis-sa.toplam_satis)) * 100 
   --     ELSE NULL 
   -- END,2) AS [KALANA GORE FIRE_ORANI%]
FROM 
    Fire f
JOIN 
    STOKLAR s ON f.sth_stok_kod = s.sto_kod
LEFT JOIN 
    Satislar sa ON f.sth_stok_kod = sa.sth_stok_kod 
                AND f.sth_cikis_depo_no = sa.sth_cikis_depo_no
				LEFT JOIN 
    Alislar al ON f.sth_stok_kod = al.sth_stok_kod 
                AND f.sth_giris_depo_no = al.sth_giris_depo_no
ORDER BY 
dbo.fn_DepoIsmi(f.sth_cikis_depo_no) ASC,
[SATISA GORE FIRE_ORANI%] DESC,
s.sto_isim asc,

f.toplam_fire DESC;