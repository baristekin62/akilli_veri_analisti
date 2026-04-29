WITH

KayitliMusteriler AS (
    SELECT DISTINCT
        s10.MUSNO,
        mk.Ad AS MusteriAdi
    FROM
        [GRFARKSERVER].[PosBack].[dbo].[SATTM010] s10 WITH(NOLOCK)
    INNER JOIN
        [GRFARKSERVER].[PosbackPromosyon].[dbo].[MusteriKart] mk WITH(NOLOCK) ON s10.MUSNO = mk.KartNo
    WHERE
        s10.MUSNO IS NOT NULL AND s10.MUSNO <> '0' AND s10.MUSNO <> '' AND s10.MUSNO <> '11111111111'
),

MusteriSatisDetaylari AS (
    SELECT
        s11.MUSNO,
        sum( IIF(s11.SNO < 0, (-1*(s11.TUTAR-s11.KDVTUT)), 0)+( IIF(s11.SNO > 0, ((s11.TUTAR-s11.KDVTUT)), 0))) AS Ciro,
        CASE
            WHEN sr.ryn_ismi = 'TAZE GIDA' AND sa.san_isim = 'MANAV' THEN 'MANAV'
            WHEN sr.ryn_ismi = 'TAZE GIDA' AND sa.san_isim <> 'MANAV' THEN 'TAZE GIDA'
            ELSE sr.ryn_ismi
        END AS SanalReyon
    FROM

        [GRFARKSERVER].[PosBack].[dbo].[SATTD011] s11 WITH(NOLOCK)
    INNER JOIN
        [STOKLAR] s WITH(NOLOCK) ON s11.STKKOD = s.sto_kod
    INNER JOIN
        [STOK_REYONLARI] sr WITH(NOLOCK) ON s.sto_reyon_kodu = sr.ryn_kod
    INNER JOIN
        [STOK_ANA_GRUPLARI] sa WITH(NOLOCK) ON s.sto_anagrup_kod = sa.san_kod
    WHERE
        s11.MUSNO IS NOT NULL AND s11.MUSNO <> '0' AND s11.MUSNO <> ''
        AND s11.BELGETIP <> '2' 
        AND sr.ryn_ismi IN ('GIDA', 'GIDA DIÞI', 'TAZE GIDA', 'NON FOOD') 
    -- ADDED THIS GROUP BY CLAUSE TO FIX THE ERROR
    GROUP BY
        s11.MUSNO,
        CASE
            WHEN sr.ryn_ismi = 'TAZE GIDA' AND sa.san_isim = 'MANAV' THEN 'MANAV'
            WHEN sr.ryn_ismi = 'TAZE GIDA' AND sa.san_isim <> 'MANAV' THEN 'TAZE GIDA'
            ELSE sr.ryn_ismi
        END
),

PivotCiro AS (
    SELECT
        km.MusteriAdi,
        km.MUSNO,
        ISNULL(SUM(CASE WHEN msd.SanalReyon = 'GIDA' THEN msd.Ciro ELSE 0 END), 0) AS Gida_Ciro,
        ISNULL(SUM(CASE WHEN msd.SanalReyon = 'GIDA DIÞI' THEN msd.Ciro ELSE 0 END), 0) AS GidaDisi_Ciro,
        ISNULL(SUM(CASE WHEN msd.SanalReyon = 'NON FOOD' THEN msd.Ciro ELSE 0 END), 0) AS NonFood_Ciro,
        ISNULL(SUM(CASE WHEN msd.SanalReyon = 'TAZE GIDA' THEN msd.Ciro ELSE 0 END), 0) AS TazeGida_ManavHaric_Ciro,
        ISNULL(SUM(CASE WHEN msd.SanalReyon = 'MANAV' THEN msd.Ciro ELSE 0 END), 0) AS Manav_Ciro,
        ISNULL(SUM(msd.Ciro), 0) AS Toplam_Musteri_Ciro
    FROM
        KayitliMusteriler km
    LEFT JOIN 
        MusteriSatisDetaylari msd ON km.MUSNO = msd.MUSNO
    GROUP BY
        km.MusteriAdi,
        km.MUSNO
)

SELECT
    p.MusteriAdi,
    p.MUSNO,
    p.Gida_Ciro,
    p.GidaDisi_Ciro,
    p.NonFood_Ciro,
    p.TazeGida_ManavHaric_Ciro,
    p.Manav_Ciro,
    p.Toplam_Musteri_Ciro,
    
    STUFF(
       (
            CASE WHEN p.Gida_Ciro = 0 THEN ', GIDA' ELSE '' END +
            CASE WHEN p.GidaDisi_Ciro = 0 THEN ', GIDA DIÞI' ELSE '' END +
            CASE WHEN p.NonFood_Ciro = 0 THEN ', NON FOOD' ELSE '' END +
            CASE WHEN p.TazeGida_ManavHaric_Ciro = 0 THEN ', TAZE GIDA' ELSE '' END +
            CASE WHEN p.Manav_Ciro = 0 THEN ', MANAV' ELSE '' END
       ), 1, 2, '' 
    ) AS AlisverisYapilmayanReyonlar
FROM
    PivotCiro p
ORDER BY
    p.Toplam_Musteri_Ciro DESC, 
    p.MusteriAdi;