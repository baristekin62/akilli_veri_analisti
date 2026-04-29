DECLARE @baslangic DATE = @P0;
DECLARE @bitis DATE = @P1;


DECLARE @onceki_baslangic DATE = DATEADD(YEAR, -1, @baslangic);
DECLARE @onceki_bitis DATE = DATEADD(YEAR, -1, @bitis);

WITH 
Hedefler AS (
    SELECT 
        ktgh_Category,
        COALESCE(SUM(CASE WHEN ktgh_Store = 101 THEN ktgh_Amount ELSE 0 END), 0) AS Ataevler_Hedef,
        COALESCE(SUM(CASE WHEN ktgh_Store = 102 THEN ktgh_Amount ELSE 0 END), 0) AS Erikli_Hedef,
        COALESCE(SUM(CASE WHEN ktgh_Store = 103 THEN ktgh_Amount ELSE 0 END), 0) AS Kutahya_Hedef,
        COALESCE(SUM(CASE WHEN ktgh_Store = 104 THEN ktgh_Amount ELSE 0 END), 0) AS Ihsaniye_Hedef,
        COALESCE(SUM(CASE WHEN ktgh_Store = 900 THEN ktgh_Amount ELSE 0 END), 0) AS Gulbahce_Hedef
    FROM KATEGORI_HEDEFLERI
    WHERE ktgh_Date BETWEEN @baslangic AND @bitis
    GROUP BY ktgh_Category
),

OncekiYilSatislar AS (
    SELECT 
        s.sto_kategori_kodu,
        COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 101 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 101 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)		AS Ataevler_GecenYil,
        COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 102 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 103 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Erikli_GecenYil,
        COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 103 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 103 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Kutahya_GecenYil,
       COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 104 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 104 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Ihsaniye_GecenYil,
       COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 900 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 900 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Gulbahce_GecenYil
    FROM STOK_HAREKETLERI sh WITH (NOLOCK)
    LEFT JOIN STOKLAR s ON s.sto_kod = sh.sth_stok_kod
    WHERE sh.sth_tarih BETWEEN @onceki_baslangic AND @onceki_bitis
      AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4)
    GROUP BY s.sto_kategori_kodu
),

BuYilSatislar AS (
    SELECT 
        s.sto_kategori_kodu,
        COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 101 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 101 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Ataevler_BuYil,
       COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 102 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 102 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Erikli_BuYil,
        COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 103 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 103 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	AS Kutahya_BuYil,
        COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 104 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 104 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Ihsaniye_BuYil,
        COALESCE(SUM(CASE WHEN sh.sth_cikis_depo_no = 900 AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4) THEN sh.sth_tutar ELSE 0 END), 0)-
COALESCE(SUM(CASE WHEN sh.sth_giris_depo_no = 900 AND sh.sth_tip = 0 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 1 
      AND sh.sth_evraktip IN (3, 13) THEN sh.sth_tutar ELSE 0 END), 0)	 AS Gulbahce_BuYil
    FROM STOK_HAREKETLERI sh WITH (NOLOCK)
    LEFT JOIN STOKLAR s ON s.sto_kod = sh.sth_stok_kod
    WHERE sh.sth_tarih BETWEEN @baslangic AND @bitis
      AND sh.sth_tip = 1 
      AND sh.sth_cins = 1 
      AND sh.sth_normal_iade = 0 
      AND sh.sth_evraktip IN (1, 4)
    GROUP BY s.sto_kategori_kodu
)

SELECT 
    dbo.fn_ReyonIsmi(s.sto_reyon_kodu)        AS Kategori_1,
    dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod)     AS Kategori_2,
    dbo.fn_AltGrupIsmi(s.sto_anagrup_kod, s.sto_altgrup_kod) AS Kategori_3,
    dbo.fn_SektorIsmi(s.sto_sektor_kodu)      AS Kategori_4,
	sk.ktg_isim      AS Kategori_isim,
    sk.ktg_kod       AS Kod,
    

    FORMAT(COALESCE(oys.Ataevler_GecenYil, 0), 'F2', 'tr-TR') AS Ataevler_GecenYil,
    FORMAT(COALESCE(h.Ataevler_Hedef, 0), 'F2', 'tr-TR') AS Ataevler_Hedef,
    FORMAT(COALESCE(bys.Ataevler_BuYil, 0), 'F2', 'tr-TR') AS Ataevler_BuYil,
    FORMAT(COALESCE(bys.Ataevler_BuYil, 0) - COALESCE(h.Ataevler_Hedef, 0), 'F2', 'tr-TR') AS Ataevler_Fark,
    CASE 
        WHEN COALESCE(oys.Ataevler_GecenYil, 0) = 0 THEN NULL
        ELSE FORMAT((COALESCE(bys.Ataevler_BuYil, 0) - COALESCE(oys.Ataevler_GecenYil, 0)) / 
             NULLIF(COALESCE(oys.Ataevler_GecenYil, 0), 0), 'P1', 'tr-TR')
    END AS Ataevler_Buyume,


    FORMAT(COALESCE(oys.Erikli_GecenYil, 0), 'F2', 'tr-TR') AS Erikli_GecenYil,
    FORMAT(COALESCE(h.Erikli_Hedef, 0), 'F2', 'tr-TR') AS Erikli_Hedef,
    FORMAT(COALESCE(bys.Erikli_BuYil, 0), 'F2', 'tr-TR') AS Erikli_BuYil,
    FORMAT(COALESCE(bys.Erikli_BuYil, 0) - COALESCE(h.Erikli_Hedef, 0), 'F2', 'tr-TR') AS Erikli_Fark,
    CASE 
        WHEN COALESCE(oys.Erikli_GecenYil, 0) = 0 THEN NULL
        ELSE FORMAT((COALESCE(bys.Erikli_BuYil, 0) - COALESCE(oys.Erikli_GecenYil, 0)) / 
             NULLIF(COALESCE(oys.Erikli_GecenYil, 0), 0), 'P1', 'tr-TR')
    END AS Erikli_Buyume,

    
    FORMAT(COALESCE(oys.Kutahya_GecenYil, 0), 'F2', 'tr-TR') AS Kutahya_GecenYil,
    FORMAT(COALESCE(h.Kutahya_Hedef, 0), 'F2', 'tr-TR') AS Kutahya_Hedef,
    FORMAT(COALESCE(bys.Kutahya_BuYil, 0), 'C2', 'tr-TR') AS Kutahya_BuYil,
    FORMAT(COALESCE(bys.Kutahya_BuYil, 0) - COALESCE(h.Kutahya_Hedef, 0), 'C2', 'tr-TR') AS Kutahya_Fark,
    CASE 
        WHEN COALESCE(oys.Kutahya_GecenYil, 0) = 0 THEN NULL
        ELSE FORMAT((COALESCE(bys.Kutahya_BuYil, 0) - COALESCE(oys.Kutahya_GecenYil, 0)) / 
             NULLIF(COALESCE(oys.Kutahya_GecenYil, 0), 0), 'P1', 'tr-TR')
    END AS Kutahya_Buyume,


    FORMAT(COALESCE(oys.Ihsaniye_GecenYil, 0), 'F2', 'tr-TR') AS Ihsaniye_GecenYil,
    FORMAT(COALESCE(h.Ihsaniye_Hedef, 0), 'F2', 'tr-TR') AS Ihsaniye_Hedef,
    FORMAT(COALESCE(bys.Ihsaniye_BuYil, 0), 'F2', 'tr-TR') AS Ihsaniye_BuYil,
    FORMAT(COALESCE(bys.Ihsaniye_BuYil, 0) - COALESCE(h.Ihsaniye_Hedef, 0), 'F2', 'tr-TR') AS Ihsaniye_Fark,
    CASE 
        WHEN COALESCE(oys.Ihsaniye_GecenYil, 0) = 0 THEN NULL
        ELSE FORMAT((COALESCE(bys.Ihsaniye_BuYil, 0) - COALESCE(oys.Ihsaniye_GecenYil, 0)) / 
             NULLIF(COALESCE(oys.Ihsaniye_GecenYil, 0), 0), 'P1', 'tr-TR')
    END AS Ihsaniye_Buyume,

    
    FORMAT(COALESCE(oys.Gulbahce_GecenYil, 0), 'F2', 'tr-TR') AS Gulbahce_GecenYil,
    FORMAT(COALESCE(h.Gulbahce_Hedef, 0), 'F2', 'tr-TR') AS Gulbahce_Hedef,
    FORMAT(COALESCE(bys.Gulbahce_BuYil, 0), 'F2', 'tr-TR') AS Gulbahce_BuYil,
    FORMAT(COALESCE(bys.Gulbahce_BuYil, 0) - COALESCE(h.Gulbahce_Hedef, 0), 'F2', 'tr-TR') AS Gulbahce_Fark,
    CASE 
        WHEN COALESCE(oys.Gulbahce_GecenYil, 0) = 0 THEN NULL
        ELSE FORMAT((COALESCE(bys.Gulbahce_BuYil, 0) - COALESCE(oys.Gulbahce_GecenYil, 0)) / 
             NULLIF(COALESCE(oys.Gulbahce_GecenYil, 0), 0), 'P1', 'tr-TR')
    END AS Gulbahce_Buyume

FROM STOK_HAREKETLERI sh WITH (NOLOCK)
LEFT JOIN STOKLAR s ON s.sto_kod = sh.sth_stok_kod
LEFT JOIN STOK_KATEGORILERI sk ON sk.ktg_kod = s.sto_kategori_kodu
LEFT JOIN Hedefler h ON h.ktgh_Category = sk.ktg_kod
LEFT JOIN OncekiYilSatislar oys ON oys.sto_kategori_kodu = s.sto_kategori_kodu
LEFT JOIN BuYilSatislar bys ON bys.sto_kategori_kodu = s.sto_kategori_kodu

WHERE sh.sth_tarih BETWEEN @baslangic AND @bitis
  --AND sh.sth_tip = 1 
  --AND sh.sth_cins = 1 
 -- AND sh.sth_normal_iade = 0 
 -- AND sh.sth_evraktip IN (1, 4)

GROUP BY 
    sk.ktg_kod, sk.ktg_isim,
    h.Ataevler_Hedef, h.Erikli_Hedef, h.Kutahya_Hedef, h.Ihsaniye_Hedef, h.Gulbahce_Hedef,
    s.sto_reyon_kodu, s.sto_anagrup_kod, s.sto_altgrup_kod, s.sto_sektor_kodu,
    oys.Ataevler_GecenYil, oys.Erikli_GecenYil, oys.Kutahya_GecenYil, oys.Ihsaniye_GecenYil, oys.Gulbahce_GecenYil,
    bys.Ataevler_BuYil, bys.Erikli_BuYil, bys.Kutahya_BuYil, bys.Ihsaniye_BuYil, bys.Gulbahce_BuYil

ORDER BY s.sto_reyon_kodu, s.sto_anagrup_kod, s.sto_altgrup_kod, s.sto_sektor_kodu, sk.ktg_kod ASC;