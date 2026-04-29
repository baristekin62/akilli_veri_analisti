SELECT 
    DISTINCT dbo.fn_ReyonIsmi(s.sto_reyon_kodu) AS Kategori,
    dbo.fn_KullaniciUzunAdi(sas.sas_create_user) AS Kayit_User,
	s.sto_kod as Stok_Kod,
    s.sto_isim AS Stok_Ad,
    CONVERT(VARCHAR(MAX),sas.sas_create_date,104) AS Kayit_Tarihi,
    CONVERT(VARCHAR(MAX),sas.sas_lastup_date,104) AS Degistirme_Tarihi,
    CONCAT(sas.sas_evrak_no_seri, '-', sas.sas_evrak_no_sira) AS Evrak_NO,
    DATEDIFF(DAY, sas.sas_create_date, sas.sas_basla_tarih) AS Gun_Fark,
    CONVERT(VARCHAR(MAX),sas.sas_basla_tarih,104) AS Baslangic_Tarihi,
   CASE WHEN CONVERT(VARCHAR(MAX),sas.sas_bitis_tarih,104)='30.12.1899' THEN '' ELSE CONVERT(VARCHAR(MAX),sas.sas_bitis_tarih,104) END AS Bitis_Tarihi,
    ROUND(tr.sas_brut_fiyat * (1 - tr.sas_isk_yuzde1 / 100) * 
                        (1 - tr.sas_isk_yuzde2 / 100) * 
                        (1 - tr.sas_isk_yuzde3 / 100) * 
                        (1 - tr.sas_isk_yuzde4 / 100) * 
                        (1 - tr.sas_isk_yuzde5 / 100), 2) AS [Girilen SAÞ],
    ISNULL(ROUND(pp.sas_brut_fiyat * (1 - pp.sas_isk_yuzde1 / 100) * 
                        (1 - pp.sas_isk_yuzde2 / 100) * 
                        (1 - pp.sas_isk_yuzde3 / 100) * 
                        (1 - pp.sas_isk_yuzde4 / 100) * 
                        (1 - pp.sas_isk_yuzde5 / 100), 2),'') AS [Önceki SAÞ],
    CASE 
        WHEN sas.sas_basla_tarih = sas.sas_bitis_tarih THEN 'Ayný güne bitiþ verilmiþ'
        WHEN sas.sas_bitis_tarih < '1899-12-30' THEN 'Bitiþ Tarihi Var'
        WHEN sas.sas_bitis_tarih = '1899-12-30' THEN 'Bitiþ tarihi yok'
        ELSE ''
    END AS Aciklama,
    CASE 
        WHEN sas.Sas_ProSas_uid > '00000000-0000-0000-0000-000000000000' THEN 'Proforma Saþ Onaylama'
        ELSE 'Normal Saþ'
    END AS Sas_Turu
FROM SATINALMA_SARTLARI sas
LEFT JOIN STOKLAR s ON s.sto_kod = sas.sas_stok_kod
LEFT JOIN (
    SELECT 
        sub.sas_stok_kod,
        sub.sas_brut_fiyat,
        sub.sas_isk_yuzde1, sub.sas_isk_yuzde2, sub.sas_isk_yuzde3, sub.sas_isk_yuzde4, sub.sas_isk_yuzde5
    FROM (
        SELECT 
            sas_stok_kod, sas_brut_fiyat, sas_isk_yuzde1, sas_isk_yuzde2, sas_isk_yuzde3, sas_isk_yuzde4, sas_isk_yuzde5,
            ROW_NUMBER() OVER (PARTITION BY sas_stok_kod ORDER BY sas_evrak_tarih DESC) AS rn
        FROM SATINALMA_SARTLARI
    ) AS sub
    WHERE sub.rn = 1
) AS tr ON tr.sas_stok_kod = sas.sas_stok_kod
LEFT JOIN (
    SELECT 
        sub.sas_stok_kod,
        sub.sas_brut_fiyat,
        sub.sas_isk_yuzde1, sub.sas_isk_yuzde2, sub.sas_isk_yuzde3, sub.sas_isk_yuzde4, sub.sas_isk_yuzde5
    FROM (
        SELECT 
            sas_stok_kod, sas_brut_fiyat, sas_isk_yuzde1, sas_isk_yuzde2, sas_isk_yuzde3, sas_isk_yuzde4, sas_isk_yuzde5,
            ROW_NUMBER() OVER (PARTITION BY sas_stok_kod ORDER BY sas_evrak_tarih DESC) AS rn
        FROM SATINALMA_SARTLARI
    ) AS sub
    WHERE sub.rn = 2
) AS pp ON pp.sas_stok_kod = sas.sas_stok_kod
WHERE 
    (sas.sas_create_date < DATEADD(DAY, -5, sas.sas_basla_tarih) 
    OR sas.sas_create_date > DATEADD(DAY, 5, sas.sas_basla_tarih))
    AND CAST(sas.sas_create_date AS DATE) <> CAST(sas.sas_belge_tarih AS DATE)
    AND sas.sas_evrak_no_seri NOT LIKE 'DVR%'
    AND sas.sas_evrak_no_seri NOT LIKE 'DEMO%'
	AND s.sto_isim NOT LIKE '%%PALET%%'
    AND sas.sas_create_date BETWEEN '2025-01-01' AND '2025-12-31'
    AND sas.sas_basla_tarih BETWEEN '2025-01-01' AND '2025-12-31'
ORDER BY DATEDIFF(DAY, sas.sas_create_date, sas.sas_basla_tarih) asc;
