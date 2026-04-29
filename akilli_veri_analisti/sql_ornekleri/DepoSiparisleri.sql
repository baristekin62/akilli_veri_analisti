SELECT 
dbo.fn_ReyonIsmi(sto_reyon_kodu) as 'Kategori',
convert(varchar(max),ssip_tarih,104) as 'Sipariş Tarihi',
ssip_evrakno_seri+' - '+convert(varchar(max),ssip_evrakno_sira) as 'Evrak No',
ssip_belgeno as 'Belge No',
sto_kod as 'Stok Kod',
sto_isim as 'Stok İsim',
ssip_miktar as 'Sipariş Miktari',
ssip_teslim_miktar 'Teslim Edilen Miktar',
(ssip_miktar-ssip_teslim_miktar) as 'Kalan Miktar',
dbo.fn_DepoIsmi(ssip_girdepo) as 'Hedef Depo',
dbo.fn_DepoIsmi(ssip_cikdepo) as 'Kaynak Depo',
case when ssip_miktar=ssip_teslim_miktar then 'Sipariş Karşılanmıştır' 
when ssip_miktar>ssip_teslim_miktar then 'Tamamlanmayan Miktar Var' 
when ssip_miktar<ssip_teslim_miktar then 'Siparişten Fazla Miktar Gelmiş'  
else '' end as 'Sipariş Durumu',
dbo.fn_KullaniciUzunAdi(ssip_create_user) AS [KAYIT EDEN]
FROM DEPOLAR_ARASI_SIPARISLER WITH (NOLOCK)
LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod=ssip_stok_kod
where ssip_tarih>=@P0 and ssip_tarih<=@P1 and ssip_girdepo=@unit
ORDER BY ssip_belgeno asc,sto_isim asc;
