    SELECT  
        CONVERT(VARCHAR(MAX), [TARIH], 104) AS Tarih,
        CASE 
            WHEN [MAGNO] = 101 THEN 'Ataevler'
            WHEN [MAGNO] = 102 THEN 'Erikli'
            WHEN [MAGNO] = 103 THEN 'Kütahya'
            WHEN [MAGNO] = 104 THEN 'Ýhsaniye'
			WHEN [MAGNO] = 105 THEN 'Ýnegöl'
            WHEN [MAGNO] = 900 THEN 'Gülbahçe'
            ELSE '' 
        END AS Maðaza,
        [KASANO],
        [KASIYER],
        PER.ADSOYAD AS KasiyerAdi,
        [PFISNO],
	  STUFF(STUFF(RIGHT('000000'+CAST(S11.[SAAT] AS VARCHAR(6)),6),3,0,':'),6,0,':') AS [SAAT],
        S11.[STKKOD],
        S10.STOKAD,
        --[BARKOD],
      CASE 
            WHEN S11.[BIRIM] = 0 THEN 'ADET' 
            WHEN S11.[BIRIM] = 1 THEN 'KG' 
            ELSE '' 
        END AS Birim,
        [BIRFIAT],
        [MIKTAR],
       [TUTAR],
      CASE 
            WHEN S11.ISLEMB = 1 THEN 'KASIYER IPTAL' 
            WHEN S11.ISLEMB = 3 THEN 'ASKINDAN IPTAL' 
			WHEN S11.ISLEMB = 4 THEN 'KAPANIP ACILMA'
			WHEN S11.ISLEMB = 2 THEN 'BELGE GECISI EA->EF' 
            ELSE '' 
        END AS IptalNedeni
    FROM [GRFARKSERVER].[PosBack].[dbo].[SATTD011] S11
    LEFT JOIN [GRFARKSERVER].[PosBack].[dbo].[STKTM010] S10 ON S11.STKKOD = S10.STKKOD
    LEFT JOIN [GRFARKSERVER].[PosBack].[dbo].[PERTT005] PER ON PER.PERNO = S11.KASIYER
    WHERE S11.TARIH >= CAST(@P0 AS DATE) AND S11.TARIH < DATEADD(day,1,CAST(@P1 AS DATE))
     
      AND S11.ISLEMB <> 0
	  GROUP BY [TARIH], 
	  [MAGNO],
	  [SAAT],
	  [ISLEMB],
	  [KASANO],
        [KASIYER],
        PER.ADSOYAD ,
        [PFISNO],
		S11.[STKKOD],
        S10.STOKAD,S11.[BIRIM],[BIRFIAT],[MIKTAR],[TUTAR]
    ORDER BY S11.TARIH ASC,S11.MAGNO, PER.ADSOYAD,PFISNO;