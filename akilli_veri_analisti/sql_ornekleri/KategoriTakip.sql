DECLARE @baslangic DATE = @P0;
DECLARE @bitisi DATE = @P1;

WITH STOK_2024 AS (
    SELECT
        s.sto_kategori_kodu,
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
    FROM STOK_HAREKETLERI sh
    JOIN STOKLAR s ON sh.sth_stok_kod = s.sto_kod
    WHERE sh.sth_tarih BETWEEN DATEADD(YEAR, -1, @baslangic) AND DATEADD(YEAR, -1, @bitisi)
    AND dbo.fn_StokIsmi(sh.sth_stok_kod) NOT IN (
        'OZEN GROSS ALISVERIS POSETI',
        'REHINLI KASA',
        'REHINSIZ SIYAH KASA',
        'MANAV IFCO KASA',
        'TCR.EURO PALET',
        'TCR.STANDART GENIS PALET',
        'TCR.CHEP (MAVI) EURO PALET',
        'TCR. TURPAL PALET'
    )
    GROUP BY s.sto_kategori_kodu
),
STOK_2025 AS (
    SELECT
        s.sto_kategori_kodu,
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
    FROM STOK_HAREKETLERI sh
    JOIN STOKLAR s ON sh.sth_stok_kod = s.sto_kod
    WHERE sh.sth_tarih BETWEEN @baslangic AND @bitisi
    AND dbo.fn_StokIsmi(sh.sth_stok_kod) NOT IN (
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
    GROUP BY s.sto_kategori_kodu
)

SELECT
    MAX(dbo.fn_ReyonIsmi(s.sto_reyon_kodu)) AS 'Kategori 1',
    MAX(dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod)) AS 'Kategori 2',
    MAX(dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod)) as 'Kategori 3',
    MAX(dbo.fn_SektorIsmi(s.sto_sektor_kodu)) AS 'Kategori 4', 
    s.sto_kategori_kodu as 'Kategori Kod',
    dbo.fn_KategoriIsmi(s.sto_kategori_kodu) as 'Kategori Ýsmi',
    
    -- 2024 data
    ISNULL(CAST(stok24.Miktar_2024 AS DECIMAL(18,2)), 0) AS '2024 Miktar',
    ISNULL(CAST(stok24.Tutar_2024 AS DECIMAL(18,2)), 0) AS '2024 Tutar',
    
    -- 2024 unit price
    ISNULL(CAST(
        CASE 
            WHEN stok24.Miktar_2024 = 0 THEN NULL
            ELSE ROUND(stok24.Tutar_2024 / NULLIF(stok24.Miktar_2024, 0), 2)
        END
    AS DECIMAL(18,2)), 0) AS '2024 Birim Fiyatý',
    
    -- 2025 data
    ISNULL(CAST(stok25.Miktar_2025 AS DECIMAL(18,2)), 0) AS '2025 Miktar',
    ISNULL(CAST(stok25.Tutar_2025 AS DECIMAL(18,2)), 0) AS '2025 Tutar',
    
    -- 2025 unit price
    ISNULL(CAST(
        CASE 
            WHEN stok25.Miktar_2025 = 0 THEN NULL
            ELSE ROUND(stok25.Tutar_2025 / NULLIF(stok25.Miktar_2025, 0), 2)
        END
    AS DECIMAL(18,2)), 0) AS '2025 Birim Fiyatý',
    
    -- Growth percentage
    CASE 
        WHEN ISNULL(stok24.Miktar_2024, 0) = 0 THEN '0'
        ELSE 
            CAST(
                ROUND(
                    (
                        (ISNULL(stok25.Miktar_2025, 0) / NULLIF(stok24.Miktar_2024, 0) - 1) * 100), 
                2) AS decimal(18,2))
    END AS 'Gerçekleþeme (%)'

FROM STOKLAR s
LEFT JOIN STOK_2024 stok24 ON s.sto_kategori_kodu = stok24.sto_kategori_kodu
LEFT JOIN STOK_2025 stok25 ON s.sto_kategori_kodu = stok25.sto_kategori_kodu
WHERE 
    (stok24.Miktar_2024 IS NOT NULL OR stok25.Miktar_2025 IS NOT NULL)
    AND s.sto_kategori_kodu IS NOT NULL

GROUP BY
    s.sto_kategori_kodu,
    stok24.Miktar_2024,
    stok24.Tutar_2024,
    stok25.Miktar_2025,
    stok25.Tutar_2025

ORDER BY
	MAX(dbo.fn_ReyonIsmi(s.sto_reyon_kodu)),
	MAX(dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod)),
    MAX(dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod)),
    MAX(dbo.fn_SektorIsmi(s.sto_sektor_kodu)), 
    s.sto_kategori_kodu,
	dbo.fn_KategoriIsmi(s.sto_kategori_kodu);