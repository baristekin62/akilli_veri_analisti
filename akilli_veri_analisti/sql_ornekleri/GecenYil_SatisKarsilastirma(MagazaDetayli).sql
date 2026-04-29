DECLARE @baslangic DATE = @P0;
DECLARE @bitisi DATE = @P1;

WITH STOK_2025 AS (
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
    WHERE sth_tarih BETWEEN DATEADD(YEAR, -1, @baslangic) AND DATEADD(YEAR, -1, @bitisi)    AND sth_cikis_depo_no=@unit
    GROUP BY sth_stok_kod
),
STOK_2026 AS (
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
        ) AS DECIMAL(18,2)) AS Miktar_2026,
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
        ) AS DECIMAL(18,2)) AS Tutar_2026
    FROM STOK_HAREKETLERI
    WHERE sth_tarih BETWEEN @baslangic AND @bitisi       AND sth_cikis_depo_no=@unit
    GROUP BY sth_stok_kod
)

SELECT
	dbo.fn_DepoIsmi(@unit) as 'Depo Adý',
    dbo.fn_ReyonIsmi(s.sto_reyon_kodu) AS 'Kategori 1',
    dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod) AS 'Kategori 2',
    dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod) as 'Kategori 3',
    dbo.fn_SektorIsmi(s.sto_sektor_kodu) AS 'Kategori 4', 
    dbo.fn_KategoriIsmi(s.sto_kategori_kodu) AS 'Kategori 5',
    s.sto_kod AS 'Stok Kod',
    s.sto_isim AS 'Stok Ýsmi',
dbo.fn_CarininIsminiBul('',s.sto_sat_cari_kod) as 'Cari Adi',
    ISNULL(CAST(stok24.Miktar_2025 AS DECIMAL(18,2)), 0) AS '2025 Miktar',
    ISNULL(CAST(stok24.Tutar_2025 AS DECIMAL(18,2)), 0) AS '2025 Tutar',
    
    ISNULL(
        CAST(
            CASE 
                WHEN ISNULL(stok24.Miktar_2025, 0) = 0 THEN NULL
                ELSE ROUND(stok24.Tutar_2025 / NULLIF(stok24.Miktar_2025, 0), 2)
            END
        AS DECIMAL(18,2))
    , 0) AS '2025 Birim Fiyatý',

    ISNULL(CAST(stok25.Miktar_2026 AS DECIMAL(18,2)), 0) AS '2026 Miktar',
    ISNULL(CAST(stok25.Tutar_2026 AS DECIMAL(18,2)), 0) AS '2026 Tutar',

    ISNULL(CAST(
        CASE 
            WHEN ISNULL(stok25.Miktar_2026, 0) = 0 THEN NULL
            ELSE ROUND(stok25.Tutar_2026 / NULLIF(stok25.Miktar_2026, 0), 2)
        END 
    AS DECIMAL(18,2)), 0) AS '2026 Birim Fiyatý',

 FORMAT(
    (
        ISNULL(stok25.Miktar_2026, 0) - ISNULL(stok24.Miktar_2025, 0)
    ) * 100.0 / NULLIF(stok24.Miktar_2025, 0), 'N2', 'tr-TR'
) AS 'Büyüme (%)',

    ISNULL(CAST(
        CASE 
            WHEN ISNULL(stok24.Miktar_2025, 0) = 0 THEN NULL
            ELSE ROUND(
                (stok24.Tutar_2025 / NULLIF(stok24.Miktar_2025, 0)) *
                ISNULL(stok25.Miktar_2026, 0), 2)
        END
    AS DECIMAL(18,2)), 0) AS 'Beklenen 2026 Tutarý',
FORMAT(
    (
        ISNULL(stok25.Tutar_2026, 0) - 
        (
            (stok24.Tutar_2025 / NULLIF(stok24.Miktar_2025, 0)) *
            ISNULL(stok25.Miktar_2026, 0)
        )
    ) * 100.0 /
    NULLIF(
        (stok24.Tutar_2025 / NULLIF(stok24.Miktar_2025, 0)) *
        ISNULL(stok25.Miktar_2026, 0)
    , 0), 'N2', 'tr-TR'
) AS 'Enflasyon (%)'

FROM STOKLAR s
LEFT JOIN STOK_2025 stok24 ON s.sto_kod = stok24.sth_stok_kod
LEFT JOIN STOK_2026 stok25 ON s.sto_kod = stok25.sth_stok_kod

WHERE 
     dbo.fn_StokIsmi(s.sto_kod) NOT IN (
        'OZEN GROSS ALISVERIS POSETI',
        'REHINLI KASA',
        'REHINSIZ SIYAH KASA',
        'MANAV IFCO KASA',
        'TCR.EURO PALET',
        'TCR.STANDART GENIS PALET',
        'TCR.CHEP (MAVI) EURO PALET',
        'TCR. TURPAL PALET',
		'TANIMSIZ',
		'SRF%%',
		'X.SPERATOR PALET %18 KDV%%',
		'X.CHEP EURO PALET',
		'X.EURO PALET %18 KDV',
		'X.TCR.CHEP GENIS PALET',
		'X.TCR.PLASTIK PALET',
		'IPTAL EDILEN URUNLER'
		
    )
    AND (stok24.Miktar_2025 IS NOT NULL OR stok25.Miktar_2026 IS NOT NULL)
	AND dbo.fn_ReyonIsmi(s.sto_reyon_kodu) NOT IN (
	'TICARI SARF',
	'TANIMSIZ',
	'ODUL KART'
	)

ORDER BY
    s.sto_reyon_kodu,
    s.sto_anagrup_kod,
    s.sto_altgrup_kod,
    s.sto_sektor_kodu;