DECLARE @StartDate DATE = @P0; -- Baþlangýç tarihi
DECLARE @EndDate DATE = @P1;   -- Bitiþ tarihi

;WITH FilteredIslemSayisi AS (
    SELECT
        MAGNO,
        CONVERT(DATE, TARIH) AS Tarih,
        DATEPART(HOUR, COALESCE(
            TRY_CAST(
                CASE
                    WHEN SAAT IS NULL THEN NULL
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 6 THEN 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 3, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 5, 2)
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 5 THEN 
                        '0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 1) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 2, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 4, 2)
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 4 THEN 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 3, 2) + ':00'
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 1 AND CAST(SAAT AS VARCHAR(10)) = '0' THEN 
                        '00:00:00'
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) BETWEEN 1 AND 3 
                         AND TRY_CAST(CAST(SAAT AS VARCHAR(10)) AS INT) IS NOT NULL THEN
                        RIGHT('0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 
                            CASE WHEN LEN(CAST(SAAT AS VARCHAR(10))) < 3 
                                 THEN LEN(CAST(SAAT AS VARCHAR(10))) ELSE 2 END), 2) + ':' +
                        RIGHT('0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 
                            CASE WHEN LEN(CAST(SAAT AS VARCHAR(10))) < 3 THEN 1 ELSE 3 END, 2), 2) + ':00'
                    ELSE NULL
                END AS TIME
            ),
            CAST('00:00:00' AS TIME)
        )) AS SaatDilimi,
        COUNT(PFISNO) AS IslemSayisiFiltreli
    FROM [GRFARKSERVER].[PosBack].[dbo].[SATTM010]
    WHERE CONVERT(DATE, TARIH) BETWEEN @StartDate AND @EndDate
        AND MAGNO IN (101,102,103,104,105)
        AND BELGETIP IN ('EA','EF','2')
        AND ISLEM = 0
    GROUP BY
        MAGNO,
        CONVERT(DATE, TARIH),
        DATEPART(HOUR, COALESCE(
            TRY_CAST(
                CASE
                    WHEN SAAT IS NULL THEN NULL
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 6 THEN 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 3, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 5, 2)
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 5 THEN 
                        '0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 1) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 2, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 4, 2)
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 4 THEN 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 3, 2) + ':00'
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 1 AND CAST(SAAT AS VARCHAR(10)) = '0' THEN 
                        '00:00:00'
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) BETWEEN 1 AND 3 
                         AND TRY_CAST(CAST(SAAT AS VARCHAR(10)) AS INT) IS NOT NULL THEN
                        RIGHT('0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 
                            CASE WHEN LEN(CAST(SAAT AS VARCHAR(10))) < 3 
                                 THEN LEN(CAST(SAAT AS VARCHAR(10))) ELSE 2 END), 2) + ':' +
                        RIGHT('0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 
                            CASE WHEN LEN(CAST(SAAT AS VARCHAR(10))) < 3 THEN 1 ELSE 3 END, 2), 2) + ':00'
                    ELSE NULL
                END AS TIME
            ),
            CAST('00:00:00' AS TIME)
        ))
),
SalesWithRobustTime AS (
    SELECT
        TARIH,
        MAGNO,
        BRUTTUT,
        KDVTUT,
        ID,
        PFISNO,
        COALESCE(
            TRY_CAST(
                CASE
                    WHEN SAAT IS NULL THEN NULL
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 6 THEN 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 3, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 5, 2)
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 5 THEN 
                        '0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 1) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 2, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 4, 2)
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 4 THEN 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 2) + ':' + 
                        SUBSTRING(CAST(SAAT AS VARCHAR(10)), 3, 2) + ':00'
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) = 1 AND CAST(SAAT AS VARCHAR(10)) = '0' THEN 
                        '00:00:00'
                    WHEN LEN(CAST(SAAT AS VARCHAR(10))) BETWEEN 1 AND 3 
                         AND TRY_CAST(CAST(SAAT AS VARCHAR(10)) AS INT) IS NOT NULL THEN
                        RIGHT('0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 1, 
                            CASE WHEN LEN(CAST(SAAT AS VARCHAR(10))) < 3 
                                 THEN LEN(CAST(SAAT AS VARCHAR(10))) ELSE 2 END), 2) + ':' +
                        RIGHT('0' + SUBSTRING(CAST(SAAT AS VARCHAR(10)), 
                            CASE WHEN LEN(CAST(SAAT AS VARCHAR(10))) < 3 THEN 1 ELSE 3 END, 2), 2) + ':00'
                    ELSE NULL
                END AS TIME
            ),
            CAST('00:00:00' AS TIME)
        ) AS ConvertedFinalTime
    FROM [GRFARKSERVER].[PosBack].[dbo].[SATTM010]
    WHERE CONVERT(DATE, TARIH) BETWEEN @StartDate AND @EndDate
        AND MAGNO IN (101,102,103,104,105)
)
SELECT
    CONVERT(VARCHAR(10), CONVERT(DATE, srt.TARIH), 104) AS SatisTarihi,
    CASE srt.MAGNO
        WHEN 101 THEN 'Ataevler'
        WHEN 102 THEN 'Erikli'
        WHEN 103 THEN 'Kütahya'
        WHEN 104 THEN 'Ýhsaniye'
		WHEN 105 THEN 'Ýnegöl'
        ELSE CAST(srt.MAGNO AS VARCHAR(10))
    END AS MagazaAdi,
    CONVERT(VARCHAR(5), DATEADD(HOUR, DATEPART(HOUR, srt.ConvertedFinalTime), CAST('00:00:00' AS TIME)), 108) +
    ' - ' +
    CONVERT(VARCHAR(5), DATEADD(HOUR, DATEPART(HOUR, srt.ConvertedFinalTime) + 1, CAST('00:00:00' AS TIME)), 108) AS SaatAraligi,
    ROUND(SUM(srt.BRUTTUT), 2) AS ToplamBrutTutar,
    ROUND(SUM(srt.KDVTUT), 2) AS ToplamKdvTutar,
    COALESCE(fis.IslemSayisiFiltreli, 0) AS IslemSayisi,
    ROUND(
        CASE
            WHEN COALESCE(fis.IslemSayisiFiltreli, 0) > 0 THEN 
                SUM(srt.BRUTTUT) / COALESCE(fis.IslemSayisiFiltreli, 0)
            ELSE 0.00
        END, 2) AS SepetOrtalamasi
FROM SalesWithRobustTime srt
LEFT JOIN FilteredIslemSayisi fis 
    ON CONVERT(DATE, srt.TARIH) = fis.Tarih
    AND srt.MAGNO = fis.MAGNO
    AND DATEPART(HOUR, srt.ConvertedFinalTime) = fis.SaatDilimi
GROUP BY
    CONVERT(DATE, srt.TARIH),
    srt.MAGNO,
    DATEPART(HOUR, srt.ConvertedFinalTime),
    fis.IslemSayisiFiltreli
ORDER BY
    CONVERT(DATE, srt.TARIH),
    srt.MAGNO,
    DATEPART(HOUR, srt.ConvertedFinalTime);
