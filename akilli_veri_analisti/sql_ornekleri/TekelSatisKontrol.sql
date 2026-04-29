SELECT DISTINCT 
      CONVERT(varchar(MAX), S11.[TARIH], 104) AS [TARIH],
      CASE 
          WHEN S11.[MAGNO] = 101 THEN 'ATAEVLER' 
          WHEN S11.[MAGNO] = 102 THEN 'ERIKLI' 
          WHEN S11.[MAGNO] = 103 THEN 'KUTAHYA' 
          WHEN S11.[MAGNO] = 104 THEN 'IHSANIYE' 
          WHEN S11.[MAGNO] = 105 THEN 'INEGOL'
          ELSE '' 
      END AS [MAGAZA],
      S11.[KASIYER] AS [KASIYER NO],  
      B.ADSOYAD,
      S11.[KASANO],
      S11.[PFISNO] AS [FIS NO],  
      RIGHT('0' + LEFT(CAST(S11.[SAAT] AS VARCHAR(6)), LEN(S11.[SAAT]) - 4), 2) + ':' +
      RIGHT('0' + LEFT(CAST(S11.[SAAT] AS VARCHAR(6)), LEN(S11.[SAAT]) - 2), 2) + ':' +
      RIGHT('0' + CAST(S11.[SAAT] AS VARCHAR(6)), 2) AS [SAAT],
      S11.[SNO],  
      S11.[BARKOD],
      S11.[STKKOD],
      S10.STOKAD,
      S11.[BIRFIAT],
      S11.[MIKTAR],
      S11.[TUTAR],

      -- ?? ÖDEME ÞEKLÝ BURADA BÝRLEÞÝYOR
      STUFF((
          SELECT DISTINCT ',' +
              CASE 
                WHEN K2.ODETIP = 0 THEN 'NAKIT' 
                WHEN K2.ODETIP = 5 THEN 'CEK' 
                WHEN K2.ODETIP IN (1,2,3,4,6,7,8,10) THEN 'K.KARTI' 
                WHEN K2.ODETIP = 9 THEN 'HAVALE' 
                ELSE '' 
              END
          FROM [GRFARKSERVER].[PosBack].[dbo].[SATTD009] K2
          WHERE K2.MAGNO  = S11.MAGNO
            AND K2.SAAT   = S11.SAAT
            AND K2.PFISNO = S11.PFISNO
            AND K2.TARIH  = S11.TARIH
            AND S11.KASANO = K2.KASANO
          FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)')
      ,1,1,'') AS [ÖDEME ÞEKLÝ],

      M.Ad AS [MUSTERI ADI],
      S11.[MUSNO],
      CASE 
          WHEN S11.[BELGETIP] = 'EF' THEN 'E-FATURA' 
          WHEN S11.[BELGETIP] = 'EA' THEN 'E-ARÞÝV' 
          ELSE '' 
      END AS [BELGE TIPI]

FROM [GRFARKSERVER].[PosBack].[dbo].[SATTD011] S11
JOIN [GRFARKSERVER].[PosBack].[dbo].[STKTM010] S10 
    ON S11.STKKOD = S10.STKKOD
INNER JOIN [GRFARKSERVER].[PosBack].[dbo].[PERTT005] B WITH(NOLOCK) 
    ON S11.KASIYER = B.PERNO 
INNER JOIN [GRFARKSERVER].[PosBackPromosyon].[dbo].[MusteriKart] M WITH(NOLOCK) 
    ON S11.[MUSNO] = M.[KartNo]
INNER JOIN [GRFARKSERVER].[PosBack].[dbo].[SATTD009] K WITH(NOLOCK) 
    ON K.MAGNO = S11.MAGNO 
    AND K.SAAT = S11.SAAT 
    AND K.PFISNO = S11.PFISNO 
    AND K.TARIH = S11.TARIH 
    AND S11.KASANO = K.KASANO

WHERE 
    S11.TARIH BETWEEN @P0 AND @P1
    --AND S11.MAGNO=@unit
    AND S10.STOKAD LIKE 'TEKEL%%'
    AND S11.BIRFIAT >= 600
    AND S11.ISLEM = 0 
    AND S11.ISLEMB = 0
    AND S11.BIRIM = 6
    AND S11.SNO > 0

ORDER BY 
    [TARIH] DESC,  
    MAGAZA ASC,
    [KASIYER NO] ASC,  
    [FIS NO] ASC,  
    [SNO] ASC,  
    [SAAT] ASC;
