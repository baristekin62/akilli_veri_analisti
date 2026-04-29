;WITH SalesData AS (
    SELECT 
        CONVERT(VARCHAR(MAX),S1.[TARIH],104) AS [Tarih],
        DATEPART(HOUR, CAST(
            LEFT(RIGHT('000000' + CAST(S1.[SAAT] AS VARCHAR(6)), 6), 2) + ':' +
            SUBSTRING(RIGHT('000000' + CAST(S1.[SAAT] AS VARCHAR(6)), 6), 3, 2) + ':' +
            RIGHT(RIGHT('000000' + CAST(S1.[SAAT] AS VARCHAR(6)), 6), 2) AS TIME
        )) AS [Hour],
        CASE 
            WHEN S1.[BELGETIP] <> '2' THEN ROUND(S1.[TUTAR], 2)
            ELSE ROUND(S1.[TUTAR], 2) * -1 
        END AS [Tutar]
    FROM 
        [GRFARKSERVER].[PosBack].[dbo].[SATTD009] S9 
        LEFT JOIN [GRFARKSERVER].[Posback].[dbo].[SATTD011] S1 
            ON S9.[TARIH] = S1.[TARIH] 
            AND S9.[MAGNO] = S1.[MAGNO] 
            AND S9.[KASANO] = S1.[KASANO] 
            AND S9.[SAAT] = S1.[SAAT]
            AND S9.[PFISNO] = S1.[PFISNO]
    WHERE 
        S1.[MAGNO] = @unit 
        AND S1.[TARIH] = '@P0'
        AND S1.[ISLEMB] NOT IN ('1', '3', '4') 
        AND S1.[ISLEM] <> '1' 
        AND S1.[SNO] > 0 
)
SELECT 
    Tarih,
    CONCAT(CAST(FLOOR(Hour) AS VARCHAR), ':00-', CAST(FLOOR(Hour) + 1 AS VARCHAR), ':00') AS [Saat Aralýðý],
    SUM(Tutar) AS [Toplam Tutar]
FROM 
    SalesData
GROUP BY 
    Tarih,
    FLOOR(Hour)
ORDER BY 
    Tarih ASC, 
    FLOOR(Hour) ASC;
