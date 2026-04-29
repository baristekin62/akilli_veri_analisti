DECLARE @baslangic DATE = @P0;
DECLARE @bitisi DATE = @P1;

WITH STOK_2024 AS (
    SELECT
        sth_stok_kod,
        CAST(SUM(
            CASE
                WHEN sth_tip = 0 AND sth_cins = 0 AND sth_normal_iade = 0 AND sth_evraktip IN (3,13)
                THEN sth_miktar
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 0 AND sth_normal_iade = 1 AND sth_evraktip IN (1,4)
                THEN sth_miktar
                ELSE 0
            END
        ) AS DECIMAL(18,2)) AS Miktar_2024,
        CAST(SUM(
            CASE
                WHEN sth_tip = 0 AND sth_cins = 0 AND sth_normal_iade = 0 AND sth_evraktip IN (3,13)
                THEN sth_tutar-(sth_iskonto1+sth_iskonto2+sth_iskonto3+sth_iskonto4+sth_iskonto5)
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 0 AND sth_normal_iade = 1 AND sth_evraktip IN (1,4)
                THEN sth_tutar-(sth_iskonto1+sth_iskonto2+sth_iskonto3+sth_iskonto4+sth_iskonto5)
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
                WHEN sth_tip = 0 AND sth_cins = 0 AND sth_normal_iade = 0 AND sth_evraktip IN (3,13)
                THEN sth_miktar
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 0 AND sth_normal_iade = 1 AND sth_evraktip IN (1,4)
                THEN sth_miktar
                ELSE 0
            END
        ) AS DECIMAL(18,2)) AS Miktar_2025,
        CAST(SUM(
            CASE
                WHEN sth_tip = 0 AND sth_cins = 0 AND sth_normal_iade = 0 AND sth_evraktip IN (3,13)
                THEN sth_tutar-(sth_iskonto1+sth_iskonto2+sth_iskonto3+sth_iskonto4+sth_iskonto5)
                ELSE 0
            END
        ) - SUM(
            CASE
                WHEN sth_tip = 1 AND sth_cins = 0 AND sth_normal_iade = 1 AND sth_evraktip IN (1,4)
                THEN sth_tutar-(sth_iskonto1+sth_iskonto2+sth_iskonto3+sth_iskonto4+sth_iskonto5)
                ELSE 0
            END
        ) AS DECIMAL(18,2)) AS Tutar_2025
    FROM STOK_HAREKETLERI
    WHERE sth_tarih BETWEEN @baslangic AND @bitisi
    GROUP BY sth_stok_kod
)

SELECT
 ISNULL(CASE WHEN san_isim='MANAV' then 'MANAV' ELSE ryn_ismi END, '') as [Reyon],
    ISNULL(san_isim, '') as [Ana Grup],
    ISNULL(sta_isim, '') as [Alt Grup],
    ISNULL(sktr_ismi, '') as [Sektör], 
    s.sto_kod AS 'Stok Kod',
    s.sto_isim AS 'Stok Ýsmi',
	--dbo.fn_CarininIsminiBul('',s.sto_sat_cari_kod) as 'Cari Adi',
    ISNULL(CAST(stok24.Miktar_2024 AS DECIMAL(18,2)), 0) AS '2024 Miktar',
    ISNULL(CAST(stok24.Tutar_2024 AS DECIMAL(18,2)), 0) AS '2024 Tutar',
    
    ISNULL(
        CAST(
            CASE 
                WHEN ISNULL(stok24.Miktar_2024, 0) = 0 THEN NULL
                ELSE CAST(ROUND(stok24.Tutar_2024 / NULLIF(stok24.Miktar_2024, 0), 2) AS DECIMAL(18,2))
            END
        AS DECIMAL(18,2))
    , 0) AS '2024 Birim Fiyatý',

    ISNULL(CAST(stok25.Miktar_2025 AS DECIMAL(18,2)), 0) AS '2025 Miktar',
    ISNULL(CAST(stok25.Tutar_2025 AS DECIMAL(18,2)), 0) AS '2025 Tutar',

    ISNULL(CAST(
        CASE 
            WHEN ISNULL(stok25.Miktar_2025, 0) = 0 THEN NULL
            ELSE CAST(ROUND(stok25.Tutar_2025 / NULLIF(stok25.Miktar_2025, 0), 2) AS DECIMAL(18,2))
        END 
    AS DECIMAL(18,2)), 0) AS '2025 Birim Fiyatý',

FORMAT(
    (
        ISNULL(stok25.Miktar_2025, 0) - ISNULL(stok24.Miktar_2024, 0)
    ) * 100.0 / NULLIF(stok24.Miktar_2024, 0), 'N2', 'tr-TR'
) AS 'Büyüme (%)',

    ISNULL(CAST(
        CASE 
            WHEN ISNULL(stok24.Miktar_2024, 0) = 0 THEN NULL
            ELSE CAST(ROUND(
                (stok24.Tutar_2024 / NULLIF(stok24.Miktar_2024, 0)) *
                ISNULL(stok25.Miktar_2025, 0), 2) AS DECIMAL(18,2))
        END
    AS DECIMAL(18,2)), 0) AS 'Beklenen 2025 Tutarý',

FORMAT(
    (
        ISNULL(stok25.Tutar_2025, 0) - 
        (
            (stok24.Tutar_2024 / NULLIF(stok24.Miktar_2024, 0)) *
            ISNULL(stok25.Miktar_2025, 0)
        )
    ) * 100.0 /
    NULLIF(
        (stok24.Tutar_2024 / NULLIF(stok24.Miktar_2024, 0)) *
        ISNULL(stok25.Miktar_2025, 0)
    , 0), 'N2', 'tr-TR'
) AS 'Enflasyon (%)'

FROM STOKLAR s
LEFT JOIN STOK_2024 stok24 ON s.sto_kod = stok24.sth_stok_kod
LEFT JOIN STOK_2025 stok25 ON s.sto_kod = stok25.sth_stok_kod
LEFT JOIN STOK_REYONLARI ON ryn_kod = s.sto_reyon_kodu
LEFT JOIN STOK_ANA_GRUPLARI ON san_kod = s.sto_anagrup_kod
LEFT JOIN STOK_ALT_GRUPLARI ON sta_kod = s.sto_altgrup_kod
LEFT JOIN STOK_SEKTORLERI ON sktr_kod=s.sto_sektor_kodu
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
        'TCR. TURPAL PALET'
    )

GROUP BY
   ryn_ismi,
    san_isim,
    sta_isim,
	sktr_ismi,
    s.sto_kod,
    s.sto_isim,
    stok24.Miktar_2024,
    stok24.Tutar_2024,
    stok25.Miktar_2025,
    stok25.Tutar_2025
	--s.sto_sat_cari_kod

ORDER BY
    ryn_ismi,
    san_isim,
    sta_isim,
	sktr_ismi;