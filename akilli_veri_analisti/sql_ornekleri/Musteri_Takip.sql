
WITH MusteriSonAlisveris AS (
    SELECT
        MUSNO,
        MAGNO,

        ROW_NUMBER() OVER(PARTITION BY MUSNO ORDER BY TARIH DESC, SAAT DESC) as rn
    FROM
        [GRFARKSERVER].[PosBack].[dbo].[SATTD011] WITH(NOLOCK)
    WHERE
        MUSNO IS NOT NULL AND MUSNO <> '0' AND MUSNO <> ''
        AND ISLEM = '0' 
),


RFM_DATA AS (
    SELECT
        S11.MUSNO,
        DATEDIFF(day, MAX(S11.TARIH), GETDATE()) AS Recency,
        COUNT(DISTINCT CONCAT(S11.TARIH, '-', S11.PFISNO, '-', S11.KASANO, '-', S11.SAAT)) AS Frequency,
        SUM(CASE WHEN S11.ISLEM = '0' THEN S11.TUTAR ELSE -S11.TUTAR END) AS Monetary
    FROM 
        [GRFARKSERVER].[PosBack].[dbo].[SATTD011] AS S11 WITH(NOLOCK)
    WHERE
        S11.TARIH >= DATEADD(year, -1, GETDATE())
        AND S11.MUSNO IS NOT NULL AND S11.MUSNO <> '0' AND S11.MUSNO <> ''
        AND S11.ISLEMB = '0'
        AND S11.BELGETIP <> '2'
    GROUP BY
        S11.MUSNO
    HAVING
        SUM(CASE WHEN S11.ISLEM = '0' THEN S11.TUTAR ELSE -S11.TUTAR END) > 0
),

-- 3. Adým: Ham deðerleri 1'den 5'e kadar skorlara dönüþtürelim.
RFM_SCORES AS (
    SELECT
        MUSNO,
        Recency,
        Frequency,
        Monetary,
        NTILE(5) OVER (ORDER BY Recency DESC) AS R_Score,
        NTILE(5) OVER (ORDER BY Frequency ASC)  AS F_Score,
        NTILE(5) OVER (ORDER BY Monetary ASC)   AS M_Score
    FROM
        RFM_DATA
),

-- 4. Adým: Skorlarý birleþtirip anlamlý segmentler oluþturalým.
RFM_FINAL AS (
    SELECT
        *,
        CAST(R_Score AS VARCHAR) + CAST(F_Score AS VARCHAR) + CAST(M_Score AS VARCHAR) AS RFM_Score_String,
        F_Score + M_Score AS FM_Score
    FROM
        RFM_SCORES
)

SELECT 
    F.MUSNO AS MusteriNo,
    MK.Ad,
    MK.Adres,
    MK.[CepTel],
    MK.Email,
    
    
    CASE MSA.MAGNO
        WHEN 101 THEN 'ATAEVLER'
        WHEN 102 THEN 'ERIKLI'
        WHEN 103 THEN 'KUTAHYA'
        WHEN 104 THEN 'IHSANIYE'
        ELSE CAST(MSA.MAGNO AS VARCHAR)
    END AS SonAlisverisMagazasi,
    
    F.Recency AS SonAlisveristenGecenGun,
    F.Frequency AS ToplamAlisverisSayisi,
    CAST(F.Monetary AS DECIMAL(18,2)) AS ToplamHarcama,
    F.RFM_Score_String AS RFM_Skoru,
    CASE 
        WHEN F.RFM_Score_String IN ('555', '554', '545', '544', '455', '454', '445') THEN 'Þampiyonlar'
        WHEN F.RFM_Score_String IN ('543', '444', '435', '355', '354', '345') THEN 'Sadýk Müþteriler'
        WHEN F.RFM_Score_String IN ('553', '551', '552', '541', '542', '533', '532', '531', '452', '451', '442', '441', '431', '432', '423', '352', '351', '342', '341', '333', '323') THEN 'Potansiyel Taþýyanlar'
        WHEN F.RFM_Score_String IN ('525', '524', '523', '522', '521', '515', '514', '513', '512', '511', '422', '421', '412', '411', '311') THEN 'Yeni Müþteriler'
        WHEN F.RFM_Score_String IN ('332', '331', '322', '321', '312', '231', '241', '251') THEN 'Ýlgilenilmesi Gerekenler'
        WHEN F.RFM_Score_string IN ('255', '254', '245', '244', '235', '234', '225', '155', '154', '145') THEN 'Risk Altýndaki Deðerli Müþteriler'
        WHEN F.RFM_Score_String IN ('111', '112', '121', '122', '123', '132', '211', '212', '221', '222') THEN 'Uyuyanlar'
        ELSE 'Diðer'
    END AS MusteriSegmenti
FROM 
    RFM_FINAL AS F

LEFT JOIN 
    [GRFARKSERVER].[PosbackPromosyon].[dbo].[MusteriKart] AS MK WITH(NOLOCK) ON F.MUSNO = MK.KartNo
LEFT JOIN
    MusteriSonAlisveris AS MSA ON F.MUSNO = MSA.MUSNO AND MSA.rn = 1 -- Sadece en son iþlemi (1 numaralý satýr) getir
ORDER BY 
    F.FM_Score DESC, F.R_Score DESC;