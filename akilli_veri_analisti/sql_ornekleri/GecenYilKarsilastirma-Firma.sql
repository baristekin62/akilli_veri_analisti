DECLARE @baslangic DATE = @P0;
DECLARE @bitisi DATE = @P1;

WITH STOK_2024 AS (
    SELECT
        sth_stok_kod,
        CAST(SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 1 AND sth_normal_iade = 0 AND sth_evraktip IN (1,4)
                THEN sth_miktar
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 0 AND sth_cins = 1 AND sth_normal_iade = 1 AND sth_evraktip IN (3,13)
                THEN sth_miktar
                ELSE 0
            END
        ) AS DECIMAL(18,2)) AS Miktar_2024,
        CAST(SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 1 AND sth_normal_iade = 0 AND sth_evraktip IN (1,4)
                THEN sth_tutar
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 0 AND sth_cins = 1 AND sth_normal_iade = 1 AND sth_evraktip IN (3,13)
                THEN sth_tutar
                ELSE 0
            END
        ) AS DECIMAL(18,2)) AS Tutar_2024
    FROM STOK_HAREKETLERI
    WHERE sth_tarih BETWEEN DATEADD(YEAR, -1, @baslangic) AND DATEADD(YEAR, -1, @bitisi)
    GROUP BY sth_stok_kod
),
STOK_2025 AS (
    SELECT
        sth_stok_kod,
        CAST(SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 1 AND sth_normal_iade = 0 AND sth_evraktip IN (1,4)
                THEN sth_miktar
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 0 AND sth_cins = 1 AND sth_normal_iade = 1 AND sth_evraktip IN (3,13)
                THEN sth_miktar
                ELSE 0
            END
        ) AS DECIMAL(18,2)) AS Miktar_2025,
        CAST(SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 1 AND sth_normal_iade = 0 AND sth_evraktip IN (1,4)
                THEN sth_tutar
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 0 AND sth_cins = 1 AND sth_normal_iade = 1 AND sth_evraktip IN (3,13)
                THEN sth_tutar
                ELSE 0
            END
        ) AS DECIMAL(18,2)) AS Tutar_2025
    FROM STOK_HAREKETLERI
    WHERE sth_tarih BETWEEN @baslangic AND @bitisi
    GROUP BY sth_stok_kod
)

SELECT
    dbo.fn_ReyonIsmi(s.sto_reyon_kodu) AS 'Kategori 1',
    dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod) AS 'Kategori 2',
    dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod) as 'Kategori 3',
    dbo.fn_SektorIsmi(s.sto_sektor_kodu) AS 'Kategori 4', 
    dbo.fn_CarininIsminiBul(0,s.sto_sat_cari_kod) as 'Cari',
    
    -- 2024 aggregated data
    ISNULL(CAST(SUM(stok24.Miktar_2024) AS DECIMAL(18,2)), 0) AS '2024 Miktar',
    ISNULL(CAST(SUM(stok24.Tutar_2024) AS DECIMAL(18,2)), 0) AS '2024 Tutar',
    
    -- 2024 unit price (weighted average)
    ISNULL(CAST(
        CASE 
            WHEN SUM(stok24.Miktar_2024) = 0 THEN NULL
            ELSE ROUND(SUM(stok24.Tutar_2024) / NULLIF(SUM(stok24.Miktar_2024), 0), 2)
        END
    AS DECIMAL(18,2)), 0) AS '2024 Birim Fiyatý',

    -- 2025 aggregated data
    ISNULL(CAST(SUM(stok25.Miktar_2025) AS DECIMAL(18,2)), 0) AS '2025 Miktar',
    ISNULL(CAST(SUM(stok25.Tutar_2025) AS DECIMAL(18,2)), 0) AS '2025 Tutar',

    -- 2025 unit price (weighted average)
    ISNULL(CAST(
        CASE 
            WHEN SUM(stok25.Miktar_2025) = 0 THEN NULL
            ELSE ROUND(SUM(stok25.Tutar_2025) / NULLIF(SUM(stok25.Miktar_2025), 0), 2)
        END
    AS DECIMAL(18,2)), 0) AS '2025 Birim Fiyatý',

    -- Growth percentage
    CASE 
        WHEN SUM(stok24.Miktar_2024) = 0 THEN '0'
        ELSE 
            CAST(ROUND(
                (SUM(ISNULL(stok25.Miktar_2025, 0)) - SUM(stok24.Miktar_2024)) * 100/ NULLIF(SUM(stok24.Miktar_2024), 0), 2) AS VARCHAR)
    END AS 'Büyüme (%)',

    -- Expected 2025 amount
    ISNULL(CAST(
        CASE 
            WHEN SUM(stok24.Miktar_2024) = 0 THEN NULL
            ELSE ROUND(
                (SUM(stok24.Tutar_2024) / NULLIF(SUM(stok24.Miktar_2024), 0)) *
                SUM(ISNULL(stok25.Miktar_2025, 0)), 2)
        END
    AS DECIMAL(18,2)), 0) AS 'Beklenen 2025 Tutarý',

    -- Inflation percentage
    CASE 
        WHEN SUM(stok24.Miktar_2024) = 0 THEN '0'
        ELSE 
          CAST(ROUND(
                (
                    SUM(ISNULL(stok25.Tutar_2025, 0)) - 
                    (
                        (SUM(stok24.Tutar_2024) / NULLIF(SUM(stok24.Miktar_2024), 0)) *
                        SUM(ISNULL(stok25.Miktar_2025, 0))
                    )
                ) * 100 /
                NULLIF(
                    (SUM(stok24.Tutar_2024) / NULLIF(SUM(stok24.Miktar_2024), 0)) *
                    SUM(ISNULL(stok25.Miktar_2025, 0))
                , 0), 2) AS VARCHAR)
    END AS 'Enflasyon (%)'

FROM STOKLAR s
LEFT JOIN STOK_2024 stok24 ON s.sto_kod = stok24.sth_stok_kod
LEFT JOIN STOK_2025 stok25 ON s.sto_kod = stok25.sth_stok_kod
WHERE 
    (stok24.Miktar_2024 IS NOT NULL OR stok25.Miktar_2025 IS NOT NULL)
    AND dbo.fn_StokIsmi(s.sto_kod) NOT IN (
        'OZEN GROSS ALISVERIS POSETI',
        'REHINLI KASA',
        'REHINSIZ SIYAH KASA',
        'MANAV IFCO KASA',
        'TCR.EURO PALET',
        'TCR.STANDART GENIS PALET',
        'TCR.CHEP (MAVI) EURO PALET',
        'TCR. TURPAL PALET',
		'TANIMSIZ'
    )

GROUP BY 
    s.sto_reyon_kodu,
    s.sto_anagrup_kod,
    s.sto_altgrup_kod,
    s.sto_sektor_kodu,
    s.sto_sat_cari_kod

ORDER BY
    s.sto_reyon_kodu,
    s.sto_anagrup_kod,
    s.sto_altgrup_kod,
    s.sto_sektor_kodu,
    s.sto_sat_cari_kod;