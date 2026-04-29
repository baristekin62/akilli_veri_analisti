DECLARE @BasTar DATE = @P0;
DECLARE @BitTar DATE = @P1;

;WITH Aylar AS (
    SELECT @BasTar AS BasTar, EOMONTH(@BasTar) AS BitTar, 0 AS Adim
    UNION ALL
    SELECT 
        DATEADD(MONTH, -1, BasTar),
        EOMONTH(DATEADD(MONTH, -1, BasTar)),
        Adim + 1
    FROM Aylar
    WHERE Adim < 24 
),
StokBilgisi AS (
    SELECT 
        sto_kod,
        sto_reyon_kodu,
        sto_altgrup_kod,
        sto_anagrup_kod,
        sto_sektor_kodu
        ,sto_kategori_kodu
    FROM STOKLAR WITH (NOLOCK)
),
OrtFiyatCTE AS (
   SELECT 
    a.BasTar,
    a.BitTar,
    sh1.sth_stok_kod AS Kod,
    SUM(CASE 
        WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 0 THEN sh1.sth_miktar
        WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 
             AND sh1.sth_evraktip IN (1,4) THEN sh1.sth_miktar * -1
        ELSE 0 
    END) AS Net_Miktar,
    SUM(CASE 
        WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 0 THEN 
            (sh1.sth_tutar 
            - ISNULL(sh1.sth_iskonto1, 0) 
            - ISNULL(sh1.sth_iskonto2, 0) 
            - ISNULL(sh1.sth_iskonto3, 0) 
            - ISNULL(sh1.sth_iskonto4, 0) 
            - ISNULL(sh1.sth_iskonto5, 0))
        WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 
             AND sh1.sth_evraktip IN (1,4) THEN 
            (sh1.sth_tutar 
            - ISNULL(sh1.sth_iskonto1, 0) 
            - ISNULL(sh1.sth_iskonto2, 0) 
            - ISNULL(sh1.sth_iskonto3, 0) 
            - ISNULL(sh1.sth_iskonto4, 0) 
            - ISNULL(sh1.sth_iskonto5, 0)) * -1
        WHEN sh1.sth_cins = 9 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 
             AND sh1.sth_evraktip IN (1,4) THEN ABS(sh1.sth_tutar) * -1
        ELSE 0 
    END) AS Net_Tutar,
    CASE 
        WHEN SUM(CASE 
            WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 0 THEN sh1.sth_miktar
            WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 
                 AND sh1.sth_evraktip IN (1,4) THEN sh1.sth_miktar * -1
            ELSE 0 
        END) > 0 
        THEN 
            SUM(CASE 
                WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 0 THEN 
                    (sh1.sth_tutar 
                    - ISNULL(sh1.sth_iskonto1, 0) 
                    - ISNULL(sh1.sth_iskonto2, 0) 
                    - ISNULL(sh1.sth_iskonto3, 0) 
                    - ISNULL(sh1.sth_iskonto4, 0) 
                    - ISNULL(sh1.sth_iskonto5, 0))
                WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 
                     AND sh1.sth_evraktip IN (1,4) THEN 
                    (sh1.sth_tutar 
                    - ISNULL(sh1.sth_iskonto1, 0) 
                    - ISNULL(sh1.sth_iskonto2, 0) 
                    - ISNULL(sh1.sth_iskonto3, 0) 
                    - ISNULL(sh1.sth_iskonto4, 0) 
                    - ISNULL(sh1.sth_iskonto5, 0)) * -1
                WHEN sh1.sth_cins = 9 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 
                     AND sh1.sth_evraktip IN (1,4) THEN ABS(sh1.sth_tutar) * -1
                ELSE 0 
            END)
            / 
            SUM(CASE 
                WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 0 THEN sh1.sth_miktar
                WHEN sh1.sth_cins = 0 AND sh1.sth_tip = 1 AND sh1.sth_normal_iade = 1 
                     AND sh1.sth_evraktip IN (1,4) THEN sh1.sth_miktar * -1
                ELSE 0 
            END)
        ELSE NULL 
    END AS Ort_Maliyet
FROM Aylar a
LEFT JOIN STOK_HAREKETLERI sh1 WITH (NOLOCK)
    ON sh1.sth_tarih BETWEEN a.BasTar AND a.BitTar
    AND sh1.sth_cins IN (0, 9)
    AND sh1.sth_tip IN (0, 1)
    AND sh1.sth_evraktip IN (1, 3, 4, 13)
GROUP BY a.BasTar, a.BitTar, sh1.sth_stok_kod
),
Maliyet AS (
    SELECT Kod, Ort_Maliyet
    FROM (
        SELECT 
            Kod, 
            Ort_Maliyet,
            ROW_NUMBER() OVER (PARTITION BY Kod ORDER BY BasTar DESC) AS rn
        FROM OrtFiyatCTE
        WHERE Ort_Maliyet IS NOT NULL
    ) t
    WHERE rn = 1
),
Satislar AS (
    SELECT
       CASE 
           WHEN sh.sth_cikis_depo_no=101 THEN 'ATAEVLER'
           WHEN sh.sth_cikis_depo_no=102 THEN 'ERIKLI'
           WHEN sh.sth_cikis_depo_no=103 THEN 'KUTAHYA'
           WHEN sh.sth_cikis_depo_no=104 THEN 'IHSANIYE' 
		   WHEN sh.sth_cikis_depo_no=105 THEN 'INEGOL' 
           ELSE 'Diðer' 
       END AS Magaza,
        sh.sth_stok_kod AS StokKodu,
        SUM(
            CASE 
                WHEN sh.sth_tip = 0 AND sh.sth_normal_iade = 1 AND sh.sth_cins = 1 THEN sh.sth_miktar * -1
                WHEN sh.sth_tip = 1 AND sh.sth_normal_iade = 0 AND sh.sth_cins = 1 THEN sh.sth_miktar
                ELSE 0
            END
        ) AS SatisMiktar,
        SUM(
            CASE 
                WHEN sh.sth_tip = 0 AND sh.sth_normal_iade = 1 AND sh.sth_cins = 1 THEN 
                    (sh.sth_tutar - (sh.sth_iskonto1 + sh.sth_iskonto2 + sh.sth_iskonto3 + sh.sth_iskonto4 + sh.sth_iskonto5 + sh.sth_iskonto6)) * -1
                WHEN sh.sth_tip = 1 AND sh.sth_normal_iade = 0 AND sh.sth_cins = 1 THEN 
                    (sh.sth_tutar - (sh.sth_iskonto1 + sh.sth_iskonto2 + sh.sth_iskonto3 + sh.sth_iskonto4 + sh.sth_iskonto5 + sh.sth_iskonto6))
                ELSE 0
            END
        ) AS NetTutar
    FROM STOK_HAREKETLERI sh WITH (NOLOCK)
    WHERE 
        sh.sth_tarih BETWEEN @BasTar AND @BitTar
        AND sh.sth_cins = 1
        AND sh.sth_tip IN (0, 1)
        AND sh.sth_evraktip IN (1, 3, 4, 13)
        AND (sh.sth_cikis_depo_no IN (101,102,103,104,105) OR sh.sth_giris_depo_no  IN (101,102,103,104,105))
    GROUP BY sh.sth_stok_kod, sh.sth_cikis_depo_no
)
SELECT
    s.Magaza,
    dbo.fn_ReyonIsmi(k.sto_reyon_kodu) AS Kategori1,
    dbo.fn_AnaGrupIsmi(k.sto_anagrup_kod) as Kategori2,
    dbo.fn_AltGrupIsmi(k.sto_anagrup_kod,k.sto_altgrup_kod) AS Kategori3,
    dbo.fn_SektorIsmi(k.sto_sektor_kodu) as Kategori4,
    k.sto_altgrup_kod,
    k.sto_kategori_kodu,
    s.StokKodu,
    dbo.fn_StokIsmi(s.StokKodu) AS StokAdi,
    ROUND(s.SatisMiktar, 2) AS Miktar,
    ROUND(s.NetTutar, 2) AS Ciro,
    ROUND(
        CASE 
            WHEN s.SatisMiktar = 0 THEN 0 
            ELSE s.NetTutar / s.SatisMiktar 
        END
    , 2) AS Ort_BirimFiyat,
    ROUND((S.SatisMiktar * O.Ort_Maliyet), 2) AS SMM,
    ROUND((S.NetTutar - (S.SatisMiktar * O.Ort_Maliyet)), 2) AS Karlilik,
    ROUND(
        CASE 
            WHEN s.NetTutar = 0 THEN 0 
            ELSE ((s.NetTutar - (s.SatisMiktar * O.Ort_Maliyet)) / s.NetTutar) * 100 
        END
    , 2) AS Yuzde,
    ROUND(O.Ort_Maliyet, 2) AS Maliyet
FROM Satislar s
LEFT JOIN StokBilgisi k ON k.sto_kod = s.StokKodu
LEFT JOIN Maliyet O ON O.Kod = S.StokKodu
ORDER BY s.Magaza, Kategori1, Kategori2, s.StokKodu
OPTION (MAXRECURSION 0);
