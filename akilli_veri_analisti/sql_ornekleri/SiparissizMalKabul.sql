SELECT 
dbo.fn_ReyonIsmi(sto_reyon_kodu) as 'Reyon Adý'
,dbo.fn_AnaGrupIsmi(sto_anagrup_kod) as 'Ana Grup Adý'
,dbo.fn_AltGrupIsmi(sto_anagrup_kod,sto_altgrup_kod) as 'Alt Grup Adý'
,convert(varchar(max),sth_tarih,104) as 'Kayýt Tarihi'
,CONCAT(sth_evrakno_seri,'-',sth_evrakno_sira) as 'Evrak No'
,MAX(sth_stok_kod) as 'Stok Kodu',
dbo.fn_StokIsmi(sth_stok_kod) as 'Stok Ýsmi',
ISNULL(max(sdp_yerkodu),'') as 'Mal Kabul Þekli',
(sth_miktar) as 'Miktar',
Case When 
sth_giris_depo_no=101 Then 'Ataevler'
When 
sth_giris_depo_no=102 then 'Erikli'
When
sth_giris_depo_no=103 then 'Kütahya'
When
sth_giris_depo_no=104 then 'Ýhsaniye'
When
sth_giris_depo_no=105 then 'Ýnegöl'
When
sth_giris_depo_no=10 then 'Gülbahçe Ana Depo'
else '' end as 'Maðaza Adi'
,dbo.fn_CarininIsminiBul('',sth_cari_kodu) as 'Cari Adý'
FROM STOK_HAREKETLERI WITH (NOLOCK)
LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod=sth_stok_kod
LEFT JOIN STOK_DEPO_DETAYLARI ON sdp_depo_kod=sto_kod and sdp_depo_no=sth_giris_depo_no
where sth_sip_uid='{00000000-0000-0000-0000-000000000000}' 
AND sth_tip=0
AND sth_cins=0
AND sth_normal_iade=0
AND sth_evraktip in (3,13)
ANd sth_tarih>='20250101'@P0
GROUP BY sto_reyon_kodu
,sto_anagrup_kod
,sth_tarih
,sth_stok_kod
,sth_giris_depo_no
,sth_evrakno_seri
,sth_evrakno_sira
,sto_altgrup_kod
,sth_cari_kodu
,sth_miktar
ORDER BY sth_tarih DESC;