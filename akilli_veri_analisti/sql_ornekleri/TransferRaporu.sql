SELECT
ISNULL((SELECT TOP 1 dbo.fn_ReyonIsmi(sto_reyon_kodu) FROM STOKLAR where sto_kod=sth_stok_kod),'') as [Kategori 1],
ISNULL((SELECT TOP 1 dbo.fn_AnaGrupIsmi(sto_anagrup_kod) FROM STOKLAR where sto_kod=sth_stok_kod),'') as [Kategori 2],
sth_tarih AS [TARIH],
sth_evrakno_seri +'-'+ convert(varchar(10),sth_evrakno_sira,104) AS [ EVRAK SERI SIRA NO],
ISNULL((SELECT TOP 1 dep_adi FROM DEPOLAR WHERE dep_no = sth_cikis_depo_no),'') AS [ÇIKIÞ DEPO ADI],
ISNULL((SELECT TOP 1 dep_adi FROM DEPOLAR WHERE dep_no = sth_giris_depo_no),'') AS [GÝRÝÞ DEPO ADI],
case when sth_evraktip=17 then dbo.fn_DepoIsmi(sth_nakliyedeposu) else '' end as [NAKLÝYE DEPO],
sth_stok_kod AS [STOK KODU],
ISNULL((SELECT TOP 1 sto_isim FROM STOKLAR WHERE sto_kod = sth_stok_kod),'') AS ADI,
(SELECT san_isim FROM STOK_ANA_GRUPLARI WHERE san_kod = ISNULL((SELECT TOP 1 sto_anagrup_kod FROM STOKLAR 
WHERE sto_kod = sth_stok_kod),'')) AS ANAGRUP,
sth_miktar AS [ TRANSFER MIKTARI ],
ISNULL((SELECT top 1 
CASE WHEN sth_birim_pntr = 1 THEN sto_birim1_ad 
when sth_birim_pntr  = 2 THEN sto_birim2_ad 
When sth_birim_pntr =3 then sto_birim3_Ad 
ELSE '' END FROM DBO.BARKOD_TANIMLARI JOIN STOKLAR ON bar_stokkodu = sto_kod WHERE (bar_stokkodu = sth_stok_kod)),'')  as BIRIM,
case when sth_evraktip=2 then 'Transfer' when sth_evraktip=17 then 'Nakliye' else '' end as [Transfer Þekli],
case when sth_evraktip=17 and sth_nakliyedurumu=0 then 'Yolda' when sth_evraktip=17 and sth_nakliyedurumu=1 then 'Teslim Edildi' else '' end as [Nakliye Durumu]
FROM STOK_HAREKETLERI AS Transfer WHERE sth_evraktip in (2,17) AND sth_tip = 2 AND sth_cins=6
AND sth_tarih >= @P0 AND sth_tarih <= @P1 AND ((sth_cikis_depo_no = @unit) OR (@unit = '')) 
ORDER BY sth_tarih , sth_cikis_depo_no asc;