
WITH FisReyonlari AS (
    SELECT DISTINCT
        S11.MAGNO,
        S11.TARIH,
        S11.KASANO,
        S11.PFISNO,
        SR.ryn_ismi
    FROM 
        [GRFARKSERVER].[PosBack].[dbo].[SATTD011] AS S11 WITH(NOLOCK)
    INNER JOIN 
        STOKLAR AS S WITH (NOLOCK) ON S.sto_kod = S11.STKKOD
    INNER JOIN 
        STOK_REYONLARI AS SR WITH (NOLOCK) ON s.sto_reyon_kodu = sr.ryn_kod
    WHERE
        S11.TARIH BETWEEN '20250101' AND '20250630' 
        
        AND S11.ISLEMB = '0'        
        AND S11.BELGETIP <> '2'     
        AND S11.ISLEM = '0'        
        AND SR.ryn_ismi IS NOT NULL
),
ReyonCiftleri AS (
    SELECT
        A.ryn_ismi AS ReyonA,
        B.ryn_ismi AS ReyonB
    FROM
        FisReyonlari AS A
    INNER JOIN
        FisReyonlari AS B ON A.MAGNO = B.MAGNO
                         AND A.TARIH = B.TARIH
                         AND A.KASANO = B.KASANO
                         AND A.PFISNO = B.PFISNO
                         AND A.ryn_ismi < B.ryn_ismi
),
CiftSayimlari AS (
    SELECT
        ReyonA,
        ReyonB,
        COUNT(*) AS BirliktelikSayisi
    FROM
        ReyonCiftleri
    GROUP BY
        ReyonA,
        ReyonB
),
TekilReyonSayimlari AS (
    SELECT
        ryn_ismi,
        COUNT(*) AS TekilFisSayisi
    FROM
        FisReyonlari
    GROUP BY
        ryn_ismi
)
SELECT TOP 5
    CS.ReyonA,
    CS.ReyonB,
    CS.BirliktelikSayisi,
    CAST(CS.BirliktelikSayisi AS REAL) * 100 / TRS_A.TekilFisSayisi AS Guven_A_dan_Bye_Yuzde,
    CAST(CS.BirliktelikSayisi AS REAL) * 100 / TRS_B.TekilFisSayisi AS Guven_B_den_Aya_Yuzde
FROM
    CiftSayimlari CS
INNER JOIN
    TekilReyonSayimlari TRS_A ON CS.ReyonA = TRS_A.ryn_ismi
INNER JOIN
    TekilReyonSayimlari TRS_B ON CS.ReyonB = TRS_B.ryn_ismi
ORDER BY
    CS.BirliktelikSayisi DESC;