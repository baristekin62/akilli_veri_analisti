WITH LatestPrices AS (
    SELECT
        sas_stok_kod,
        sas_net_satis_kdvli,
        ROW_NUMBER() OVER (PARTITION BY sas_stok_kod ORDER BY sas_basla_tarih DESC) AS rn
    FROM SATINALMA_SARTLARI
),
DepoDetayi AS (
    SELECT 
        sdp_depo_kod,
        sdp_satisdursun,
        sdp_Pasif_fl,
        sdp_depo_no
    FROM STOK_DEPO_DETAYLARI
) 

SELECT DISTINCT
    s.sto_kod AS [STOK KODU],
    s.sto_isim AS [STOK ÝSMÝ],
    dbo.fn_StokSatisFiyati(s.sto_kod, 1, 0, 0) AS [SATIÞ FÝYATI],
    ROUND(lp.sas_net_satis_kdvli, 2) AS [SAÞ KVDLÝ],
    CONCAT(
        ROUND(
            CASE 
                WHEN dbo.fn_StokSatisFiyati(s.sto_kod, 1, 0, 0) = 0 
                THEN 0 
                ELSE ((dbo.fn_StokSatisFiyati(s.sto_kod, 1, 0, 0) - ROUND(lp.sas_net_satis_kdvli, 2)) / dbo.fn_StokSatisFiyati(s.sto_kod, 1, 0, 0) * 100) 
            END, 
            2
        ), 
        '%'
    ) AS [KAR MARJI],
    ISNULL(CASE WHEN dd.sdp_satisdursun = 0 THEN 'Satýþa Açýk' ELSE 'Satýþa Kapalý' END, '') AS 'Satýþ Durumu',
    ISNULL(CASE WHEN dd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END, '') AS 'Aktif/Pasif',
    CASE 
        WHEN COUNT(DISTINCT dd.sdp_depo_no) > 1 THEN STRING_AGG(dd.sdp_depo_no, ', ') 
        ELSE ''
    END AS 'Depo Numaralarý',
    ISNULL((cari_per_adi + ' ' + cari_per_soyadi), 'TANIMSIZ SORUMLU') AS [ÜRÜN SORUMLUSU]
FROM STOKLAR s
LEFT OUTER JOIN LatestPrices lp ON s.sto_kod = lp.sas_stok_kod AND lp.rn = 1
LEFT JOIN CARI_PERSONEL_TANIMLARI ON cari_per_kod = sto_urun_sorkod
LEFT OUTER JOIN DepoDetayi DD ON s.sto_kod = dd.sdp_depo_kod
WHERE ROUND(lp.sas_net_satis_kdvli, 2) > dbo.fn_StokSatisFiyati(s.sto_kod, 1, 0, 0)
AND s.sto_isim NOT LIKE 'SRF.%' 
AND s.sto_isim NOT LIKE 'TCR.%' 
AND s.sto_isim NOT LIKE 'KDV%' 
AND s.sto_isim NOT LIKE 'KIRTASIYE' 
AND s.sto_isim NOT LIKE 'TEK.DIS%' 
AND s.sto_isim NOT LIKE 'TEK DIS%' 
AND s.sto_isim NOT LIKE 'IPTAL%' 
AND s.sto_isim NOT LIKE 'TANIMSIZ%' 
AND s.sto_isim NOT LIKE 'XXXX%'    
AND s.sto_isim NOT LIKE 'TEK ELK PSU 2.7.A (ALARM CIHAZI ADAPTOR)'
AND s.sto_isim NOT LIKE 'X.RPT PLASTK KASA 400x600x160 TURUNCU' 
AND s.sto_isim NOT LIKE 'SISTEM DOUBLE CEK POINT ANTENI' 
AND s.sto_isim NOT LIKE 'TEK CHEKPOINT ANTEN KABLOSU RGU 179' 
AND s.sto_isim NOT LIKE 'URETIM%' 
AND s.sto_isim NOT LIKE 'IPTAL%' 
AND s.sto_isim NOT LIKE 'TEK.DMR%' 
AND s.sto_isim NOT LIKE 'X.SPERATOR PALET %18 KDV%'
AND s.sto_isim NOT LIKE 'X.RPT PLASTK KASA%'
AND s.sto_isim NOT LIKE 'OZEN GROSS ALISVERIS POSETI BUYUK'
AND dbo.fn_StokSatisFiyati(s.sto_kod, 1, 0, 0) != 0
GROUP BY 
    s.sto_kod, 
    s.sto_isim, 
    dbo.fn_StokSatisFiyati(s.sto_kod, 1, 0, 0), 
    lp.sas_net_satis_kdvli, 
    dd.sdp_satisdursun, 
    dd.sdp_Pasif_fl, 
    cari_per_adi, 
    cari_per_soyadi
ORDER BY s.sto_isim ASC;
