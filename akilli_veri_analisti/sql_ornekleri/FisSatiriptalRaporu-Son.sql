 SELECT  
        CONVERT(VARCHAR(MAX), [TARIH], 104) AS Tarih,
        CASE 
            WHEN [MAGNO] = 101 THEN 'Ataevler'
            WHEN [MAGNO] = 102 THEN 'Erikli'
            WHEN [MAGNO] = 103 THEN 'Kütahya'
            WHEN [MAGNO] = 104 THEN 'Ýhsaniye'
            WHEN [MAGNO] = 900 THEN 'Gülbahçe'
            ELSE '' 
        END AS Maðaza,
        [KASANO],
        [KASIYER],
        PER.ADSOYAD AS KasiyerAdi,
        [PFISNO],
        RIGHT('0' + LEFT(CAST(S11.[SAAT] AS VARCHAR(6)), LEN(S11.[SAAT]) - 4), 2) + ':' +
      RIGHT('0' + LEFT(CAST(S11.[SAAT] AS VARCHAR(6)), LEN(S11.[SAAT]) - 2), 2) + ':' +
      RIGHT('0' + CAST(S11.[SAAT] AS VARCHAR(6)), 2) AS [SAAT],
        S11.[STKKOD],
        S10.STOKAD,
        [BARKOD],
        CASE 
            WHEN S11.[BIRIM] = 0 THEN 'ADET' 
            WHEN S11.[BIRIM] = 1 THEN 'KG' 
            ELSE '' 
        END AS Birim,
        [BIRFIAT],
        [MIKTAR],
        [TUTAR]
    FROM [GRFARKSERVER].[PosBack].[dbo].[SATTD011] S11
    LEFT JOIN [GRFARKSERVER].[PosBack].[dbo].[STKTM010] S10 ON S11.STKKOD = S10.STKKOD
    LEFT JOIN [GRFARKSERVER].[PosBack].[dbo].[PERTT005] PER ON PER.PERNO = S11.KASIYER
    WHERE CAST(TARIH AS DATE) BETWEEN  CAST(@P0 AS DATE) AND CAST(@P1 AS DATE)
      AND SNO < 0 and S10.[STOKAD] NOT LIKE 'OZEN GROSS ALISVERIS POSETI' AND S11.[MAGNO]=@unit
    ORDER BY S11.TARIH, S11.MAGNO, S11.KASANO, S11.KASIYER, S11.PFISNO;