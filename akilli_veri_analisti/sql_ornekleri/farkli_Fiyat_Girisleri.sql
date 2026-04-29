WITH AlisHareketleriNet AS (
    SELECT
        S.sto_kod,
        S.sto_isim,
        SH.sth_cari_kodu,
        SH.sth_fat_uid,
         S.sto_reyon_kodu,
        CASE
            WHEN SH.sth_miktar <> 0 THEN

                (SH.sth_tutar - ( ISNULL(SH.sth_iskonto1,0) + ISNULL(SH.sth_iskonto2,0) + ISNULL(SH.sth_iskonto3,0) + ISNULL(SH.sth_iskonto4,0) + ISNULL(SH.sth_iskonto5,0) + ISNULL(SH.sth_iskonto6,0))) / SH.sth_miktar
            ELSE 0
        END AS NetBirimFiyat
    FROM
        MikroDB_V16_OZEN_GROSS.dbo.STOKLAR AS S
    INNER JOIN
        MikroDB_V16_OZEN_GROSS.dbo.STOK_HAREKETLERI AS SH ON S.sto_kod = SH.sth_stok_kod
    INNER JOIN
        MikroDB_V16_OZEN_GROSS.dbo.CARI_HESAPLAR AS C ON SH.sth_cari_kodu = C.cari_kod
    WHERE
        (SH.sth_evraktip = 3 OR SH.sth_evraktip = 13)
        AND SH.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}'

        AND SH.sth_tarih >=@P0 AND SH.sth_tarih <=@P1
        AND SH.sth_cins = 0  
        AND SH.sth_normal_iade = 0 
        AND SH.sth_tip = 0    
        AND NOT (
            S.sto_isim LIKE N'GZT%' OR S.sto_isim LIKE N'KDV%' OR
            S.sto_isim LIKE N'MANAV%' OR S.sto_isim LIKE N'M %' OR
            S.sto_isim LIKE N'REHIN%' OR S.sto_isim LIKE N'SRF%' OR
            S.sto_isim LIKE N'TANIMSIZ%' OR S.sto_isim LIKE N'X.MANAV%'     OR        S.sto_isim LIKE N'TCR%' 
        )
)
SELECT
CASE WHEN A.sto_reyon_kodu ='100' THEN 'GIDA' WHEN    A.sto_reyon_kodu ='200'  THEN 'TAZE GIDA'
WHEN    A.sto_reyon_kodu ='300'  THEN 'GIDA DIÞI'         WHEN    A.sto_reyon_kodu ='400'  THEN 'NON FOOD'
ELSE 'DÝÐER KAT.' END AS "KATEGORÝ",
    A.sto_kod                                       AS "Stok Kodu",
    A.sto_isim                                      AS "Stok Adý",
    COUNT(DISTINCT A.sth_cari_kodu)                 AS "Kaç Ayrý Cari Var",
    COUNT(DISTINCT A.sth_fat_uid)                   AS "Kaç Ayrý Evrak Var",
    COUNT(DISTINCT A.NetBirimFiyat)                 AS "Kaç Ayrý Fiyat",
   ROUND( MIN(A.NetBirimFiyat)  ,2)                          AS "Minimum Alýþ",
    ROUND(MAX(A.NetBirimFiyat),2)                            AS "Maximum Alýþ",
    CASE
        WHEN MIN(A.NetBirimFiyat) > 0 AND MIN(A.NetBirimFiyat) <> MAX(A.NetBirimFiyat) THEN
          round(  ((MAX(A.NetBirimFiyat) - MIN(A.NetBirimFiyat)) / MIN(A.NetBirimFiyat)) * 100    ,2)
        ELSE 0
    END AS "Oran"
FROM
    AlisHareketleriNet A
GROUP BY
    A.sto_kod, A.sto_isim, A.sto_reyon_kodu
HAVING
    COUNT(DISTINCT A.NetBirimFiyat) > 1
ORDER BY
    "Oran" DESC;