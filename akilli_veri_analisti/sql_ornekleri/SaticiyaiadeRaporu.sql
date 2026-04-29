-----SALIH KUCUK 15.09.2019 URUN BAZINDA DETAYLI FÝRMAYA IADE RAPORU

SELECT
ISNULL((SELECT TOP 1 dbo.fn_ReyonIsmi(sto_reyon_kodu) from STOKLAR where sto_kod=sth_stok_kod),'') as [KATEGORÝ 1],
ISNULL((SELECT TOP 1 dbo.fn_AnagrupIsmi(sto_anagrup_kod) from STOKLAR where sto_kod=sth_stok_kod),'') as [KATEGORÝ 2],
sth_tarih AS [TARIH],
sth_evrakno_seri +'-'+ convert(varchar(10),sth_evrakno_sira,104) AS [ EVRAK SERI SIRA NO],
ISNULL((SELECT TOP 1 dep_adi FROM DEPOLAR WHERE dep_no = sth_cikis_depo_no),'') AS [DEPO ADI],
sth_stok_kod AS [STOK KODU],
ISNULL((SELECT TOP 1 sto_isim FROM STOKLAR WHERE sto_kod = sth_stok_kod),'') AS ADI,
sth_cari_kodu AS [CARÝ KODU],
ISNULL((SELECT  TOP 1 cari_unvan1 FROM CARI_HESAPLAR WHERE (cari_kod = sth_cari_kodu)), '') AS [CARÝ ADI], 
(SELECT san_isim FROM STOK_ANA_GRUPLARI WHERE san_kod = ISNULL((SELECT TOP 1 sto_anagrup_kod FROM STOKLAR 
WHERE sto_kod = sth_stok_kod),'')) AS ANAGRUP,
sth_miktar AS [ IADE MIKTARI ],
--ISNULL((SELECT top 1 CASE WHEN bar_birimpntr = 1 THEN 'ADET' ELSE 'KÝLOGRAM' END FROM DBO.BARKOD_TANIMLARI WHERE (bar_stokkodu = sth_stok_kod)),'')  as BIRIM,
ISNULL((SELECT top 1 
CASE WHEN sth_birim_pntr = 1 THEN sto_birim1_ad 
when sth_birim_pntr  = 2 THEN sto_birim2_ad 
When sth_birim_pntr =3 then sto_birim3_Ad 
ELSE '' END FROM DBO.BARKOD_TANIMLARI JOIN STOKLAR ON bar_stokkodu = sto_kod WHERE (bar_stokkodu = sth_stok_kod)),'')  as BIRIM,
sth_tutar AS [IADE TUTAR KDV HARIC ],
sth_vergi AS [VERGÝ TUTAR],
sth_tutar + sth_vergi as [ IADE TUTAR KDV DAHIL],
case when sth_fat_uid = '00000000-0000-0000-0000-000000000000' then 'Ýrsaliye' when sth_fat_uid > '00000000-0000-0000-0000-000000000000' then 'Faturalaþmýþ' else '' end as [Ýrs/Fat]
FROM STOK_HAREKETLERI AS IADE WHERE sth_evraktip = 1 AND sth_normal_iade = 1
AND sth_tarih >= @P0 AND sth_tarih <= @P1 --AND ((sth_cikis_depo_no = @unit) OR (@unit = '')) 

ORDER BY sth_tarih