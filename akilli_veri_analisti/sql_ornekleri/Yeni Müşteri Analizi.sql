WITH AyBazliYeniMusteri AS (
    SELECT
        FORMAT(s10.TARIH, 'yyyy-MM') AS YilAy,
        COUNT(DISTINCT s10.MUSNO) AS YeniMusteriSayisi
    FROM [GRFARKSERVER].[PosBack].[dbo].[SATTM010] s10
    WHERE s10.TARIH BETWEEN '20241201' AND '20250731'
      AND s10.MUSNO IS NOT NULL AND s10.MUSNO <> '0' AND s10.MUSNO <> ''
      AND NOT EXISTS (
          SELECT 1
          FROM [GRFARKSERVER].[PosBack].[dbo].[SATTM010] prev
          WHERE prev.MUSNO = s10.MUSNO
            AND prev.TARIH < DATEFROMPARTS(YEAR(s10.TARIH), MONTH(s10.TARIH), 1)
      )
    GROUP BY FORMAT(s10.TARIH, 'yyyy-MM')
),
DegisimHesap AS (
    SELECT
        YilAy,
        YeniMusteriSayisi,
        LAG(YeniMusteriSayisi) OVER (ORDER BY YilAy) AS OncekiAyMusteri
    FROM AyBazliYeniMusteri
)
SELECT
    YilAy,
    YeniMusteriSayisi,
    OncekiAyMusteri,
    CASE 
        WHEN OncekiAyMusteri IS NULL OR OncekiAyMusteri = 0 THEN NULL
        ELSE ROUND((YeniMusteriSayisi - OncekiAyMusteri) * 100.0 / OncekiAyMusteri, 2)
    END AS DegisimYuzde
FROM DegisimHesap
ORDER BY YilAy;
