;WITH Satislar AS (
    SELECT 
        SR.ryn_ismi as [Kategori1],
        SA.san_isim as [Kategori2],
        ST.sta_isim as [Kategori3],
        ss.sktr_ismi as [Kategori4],
        CONVERT(varchar(10), S11.[TARIH], 104) AS [TARIH],
        CASE 
            WHEN S11.[MAGNO] = 101 THEN 'ATAEVLER' 
            WHEN S11.[MAGNO] = 102 THEN 'ERIKLI' 
            WHEN S11.[MAGNO] = 103 THEN 'KUTAHYA' 
            WHEN S11.[MAGNO] = 104 THEN 'IHSANIYE' 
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
        (CASE S11.ISLEM WHEN '0' THEN 1 ELSE -1 END * S11.MIKTAR) as [Miktar],
        (CASE S11.ISLEM WHEN '0' THEN 1 ELSE -1 END * S11.TUTAR) as [Tutar],
        ROW_NUMBER() OVER (
            PARTITION BY 
                S11.TARIH, S11.KASIYER, S11.KASANO, S11.PFISNO, S11.SAAT, S11.SNO
            ORDER BY S11.STKKOD
        ) AS rn
    FROM [GRFARKSERVER].[PosBack].[dbo].[SATTD011] S11
    LEFT JOIN [GRFARKSERVER].[PosBack].[dbo].[STKTM010] S10 ON S11.STKKOD = S10.STKKOD
    LEFT JOIN [GRFARKSERVER].[PosBack].[dbo].[PERTT005] B WITH(NOLOCK) ON S11.KASIYER = B.PERNO 
    LEFT JOIN [GRFARKSERVER].[PosBack].[dbo].[SATTD009] K WITH(NOLOCK) 
        ON K.MAGNO = S11.MAGNO 
        AND K.SAAT = S11.SAAT 
        AND K.PFISNO = S11.PFISNO 
        AND K.TARIH = S11.TARIH 
        AND S11.KASANO = K.KASANO
    LEFT JOIN STOKLAR S WITH (NOLOCK) ON S.sto_kod=S11.[STKKOD]
    LEFT JOIN STOK_REYONLARI SR WITH (NOLOCK) ON  s.sto_reyon_kodu = sr.ryn_kod
    LEFT JOIN STOK_ANA_GRUPLARI SA WITH (NOLOCK) ON S.sto_anagrup_kod = SA.san_kod
    LEFT JOIN STOK_ALT_GRUPLARI ST WITH (NOLOCK) ON ST.sta_kod= S.sto_altgrup_kod
    LEFT JOIN STOK_SEKTORLERI SS WITH (NOLOCK) ON SS.sktr_kod = S.sto_sektor_kodu
    WHERE 
        S11.TARIH BETWEEN @P0 AND @P1
       -- AND S11.[MAGNO]=@unit
        AND S11.ISLEMB = '0'
        AND S11.BELGETIP <> '2'
)
SELECT *
FROM Satislar
WHERE rn = 1
ORDER BY 
    [Kategori1] ASC,
    [Kategori2] ASC,
    [Kategori3] ASC,
    [Kategori4] ASC,
    [TARIH] DESC,  
    MAGAZA ASC,
    [KASIYER NO] ASC,  
    [FIS NO] ASC,  
    [SNO] ASC,  
    [SAAT] ASC;
