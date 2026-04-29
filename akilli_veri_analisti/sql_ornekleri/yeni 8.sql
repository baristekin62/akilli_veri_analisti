select
	   DISTINCT dbo.fn_ReyonIsmi(r.sto_reyon_kodu) as Kategori                                                                                                                                                                                 ,
	   dbo.fn_KullaniciUzunAdi(ss.sas_create_user) as Kayit_User                                                                                                                                                                               ,
	   r.sto_isim                                                                                                                                                                                                                              ,
	   CONVERT(VARCHAR(MAX),ss.sas_create_date,104)                                                                                                                                                                        as Kayit_Tarihi     ,
	   CONVERT(VARCHAR(MAX),ss.sas_lastup_date,104)                                                                                                                                                                        as Degistirme_Tarihi,
	   CONCAT(ss.sas_evrak_no_seri,'-',ss.sas_evrak_no_sira)                                                                                                                                                               AS Evrak_NO         ,
	   DATEDIFF(DAY,ss.sas_create_date,SS.sas_basla_tarih)                                                                                                                                                                 AS Gun_Fark         ,
	   CONVERT(VARCHAR(MAX),ss.sas_basla_tarih,104)                                                                                                                                                                        as Baslangic_Tarihi ,
	   CONVERT(VARCHAR(MAX),ss.sas_bitis_tarih,104)                                                                                                                                                                        as Bitis_Tarihi     ,
	   CAST(ROUND((tr.sas_brut_fiyat * (1 - tr.sas_isk_yuzde1 / 100) * (1 - tr.sas_isk_yuzde2 / 100) * (1 - tr.sas_isk_yuzde3 / 100) * (1 - tr.sas_isk_yuzde4 / 100) * (1 - tr.sas_isk_yuzde5 / 100)), 2) AS VARCHAR(MAX)) AS [Bugünkü SAŞ]    ,
	   CAST(ROUND((pp.sas_brut_fiyat * (1 - pp.sas_isk_yuzde1 / 100) * (1 - pp.sas_isk_yuzde2 / 100) * (1 - pp.sas_isk_yuzde3 / 100) * (1 - pp.sas_isk_yuzde4 / 100) * (1 - pp.sas_isk_yuzde5 / 100)), 2) AS VARCHAR(MAX)) AS [Önceki SAŞ]     ,
	   CASE
	   WHEN
		   CONVERT(VARCHAR(MAX),ss.sas_basla_tarih,104)=CONVERT(VARCHAR(MAX),ss.sas_bitis_tarih,104)
	   THEN
		   'Aynı güne bitiş verilmiş'
	   WHEN
		   CONVERT(VARCHAR(MAX),ss.sas_basla_tarih,104)    <> CONVERT(VARCHAR(MAX),ss.sas_bitis_tarih,104)
		   AND CONVERT(VARCHAR(MAX),ss.sas_bitis_tarih,104)<'30.12.1899'
	   THEN
		   'Bitiş Tarihi Var'
	   when
		   CONVERT(VARCHAR(MAX),ss.sas_bitis_tarih,104)='30.12.1899'
	   THEN
		   'Bitiş tarihi yok'
	   else
		   ''
	   end as Aciklama,
	   case
	   when
		   ss.Sas_ProSas_uid>'00000000-0000-0000-0000-000000000000'
	   then
		   'Proforma Saş Onaylama'
	   else
		   'Normal Saş'
	   end as Sas_Turu
from
	   SATINALMA_SARTLARI ss
outer apply
	   (
			  SELECT
					 sto_isim,
					 sto_reyon_kodu
			  from
					 STOKLAR s
			  WHERE
					 s.sto_kod=ss.sas_stok_kod) r
outer apply
	   (
	   (
			  SELECT
					 s.sto_kod            ,
					 s.sto_isim           ,
					 ss.sas_evrak_tarih   ,
					 ss.sas_basla_tarih   ,
					 ss.sas_bitis_tarih   ,
					 ss.sas_brut_fiyat    ,
					 ss.sas_evrak_no_seri ,
					 ss.sas_evrak_no_sira ,
					 ss.sas_isk_yuzde1    ,
					 ss.sas_isk_yuzde2    ,
					 ss.sas_isk_yuzde3    ,
					 ss.sas_isk_yuzde4    ,
					 ss.sas_isk_yuzde5    ,
					 ss.sas_net_alis_kdvli,
					 ROW_NUMBER() OVER (PARTITION BY s.sto_kod ORDER BY ss.sas_evrak_tarih DESC) AS rn
			  FROM
					 STOKLAR s JOIN SATINALMA_SARTLARI ss ON s.sto_kod = ss.sas_stok_kod
			  WHERE
					 CAST(ss.sas_evrak_tarih AS DATE) = CAST(GETDATE() AS DATE) )) AS tr LEFT JOIN
	   (
			  SELECT
					 s.sto_kod           ,
					 ss.sas_brut_fiyat   ,
					 ss.sas_evrak_no_seri,
					 ss.sas_evrak_no_sira,
					 ss.sas_isk_yuzde1   ,
					 ss.sas_isk_yuzde2   ,
					 ss.sas_isk_yuzde3   ,
					 ss.sas_isk_yuzde4   ,
					 ss.sas_isk_yuzde5   ,
					 ROW_NUMBER() OVER (PARTITION BY s.sto_kod ORDER BY ss.sas_evrak_tarih DESC) AS rn
			  FROM
					 STOKLAR s JOIN SATINALMA_SARTLARI ss ON s.sto_kod = ss.sas_stok_kod ) AS pp
ON
	   tr.sto_kod = pp.sto_kod
WHERE
	   CONVERT(VARCHAR(MAX),ss.sas_basla_tarih,104)>='01.05.2024'
AND    CONVERT(VARCHAR(MAX),ss.sas_create_date,104)>='01.05.2024'
AND    DATEDIFF(DAY,ss.sas_create_date,SS.sas_basla_tarih) NOT BETWEEN '-5' AND '5'
AND    CAST(ss.sas_create_date AS DATE)<>cast(SS.sas_belge_tarih as DATE)
AND    ss.sas_evrak_no_seri not        like 'DVR%%'
AND    ss.sas_evrak_no_seri not        like 'DEMO%%'
	   --AND CAST(ss.sas_create_date AS DATE) BETWEEN '2025-03-01' AND '2025-03-31'
	   --AND CAST(ss.sas_basla_tarih AS DATE) BETWEEN '2025-02-01' AND '2025-02-28'
GROUP BY
	   CONCAT(ss.sas_evrak_no_seri,'-',ss.sas_evrak_no_sira),
	   SS.sas_create_date                                   ,
	   ss.sas_basla_tarih                                   ,
	   ss.sas_bitis_tarih                                   ,
	   r.sto_reyon_kodu                                     ,
	   ss.sas_create_user                                   ,
	   ss.Sas_ProSas_uid                                    ,
	   r.sto_isim                                           ,
	   ss.sas_lastup_date                                   ,
	   tr.sas_isk_yuzde1                                    ,
	   tr.sas_isk_yuzde2                                    ,
	   tr.sas_isk_yuzde3                                    ,
	   tr.sas_isk_yuzde4                                    ,
	   tr.sas_isk_yuzde5                                    ,
	   tr.sas_brut_fiyat                                    ,
	   pp.sas_isk_yuzde1                                    ,
	   pp.sas_isk_yuzde2                                    ,
	   pp.sas_isk_yuzde3                                    ,
	   pp.sas_isk_yuzde4                                    ,
	   pp.sas_isk_yuzde5                                    ,
	   pp.sas_brut_fiyat
order by
	   DATEDIFF(DAY,ss.sas_create_date,SS.sas_basla_tarih) DESC
;