SELECT TOP 100 PERCENT
dbo.fn_DepoIsmi(ssip_girdepo) as 'Mağaza Adı',
dbo.fn_ReyonIsmi(sto_reyon_kodu) as 'Kategori 1',
dbo.fn_AnaGrupIsmi(sto_anagrup_kod) as 'Kategori 2',
ssip_stok_kod AS [Stok Kod] /* KODU */ ,
sto_isim AS [Stok Adı] /* ADI */ ,
sto_birim1_ad as 'Birim',
(sto_birim2_katsayi*(-1)) as 'Koli İçi',
convert(varchar(max),ssip_tarih,104) AS [Sipariş Tarihi] /* TARÝH */ ,
SUM(ssip_miktar) AS [Sipariş Miktarı] ,
sum(ssip_teslim_miktar) as 'Teslim Miktarı',
SUM(dbo.fn_Evrak_Kalan_Miktar(ssip_miktar,ssip_teslim_miktar,ssip_kapat_fl)) AS [Kalan Miktar],
dbo.fn_DepodakiMiktar(sto_kod,10,ssip_tarih) as 'Gülbahçe Depo Stok Miktarı',
dbo.fn_DepodakiMiktar(sto_kod,5,ssip_tarih) as 'Samanlı Depo Stok Miktarı',
--dbo.fn_DateTimeKontrol(ssip_teslim_tarih) AS [msg_S_0405] /* TES.TARÝHÝ */ ,
ssip_evrakno_seri +'-'+ convert(varchar(max),ssip_evrakno_sira,102) AS [Evrak No],
CASE WHEN MIN(TRY_CAST(ssip_belgeno AS INT)) IS NOT NULL THEN 'Kategori Siparişi' 
    ELSE 'Mağaza Siparişi' 
END AS 'Sipariş Kimden'
--ssip_projekodu AS [msg_S_0116] /* PROJE KODU */ ,
--dbo.fn_ProjeIsmi(ssip_projekodu) AS [#msg_S_0117] /* PROJE ADI */ ,
--ssip_sormerkezi AS [msg_S_0118] /* SOR.MERK.KODU */ ,
--dbo.fn_SorumlulukMerkeziIsmi(ssip_sormerkezi) AS [#msg_S_0119] /* SOR.MERK.ÝSMÝ */ ,
--ssip_cikdepo AS [msg_S_0295] /* KAYNAK DEPO */ ,
--dbo.fn_DepoIsmi(ssip_cikdepo) AS [msg_S_2511] /* KAYNAK DEPO ADI*/ ,
--ssip_girdepo AS [msg_S_0296] /* HEDEF DEPO */,
--ssip_kapat_fl,
--dbo.fn_DepoIsmi(ssip_girdepo) AS [msg_S_2512] /* HEDEF DEPO ADI*/
FROM dbo.DEPOLAR_ARASI_SIPARISLER WITH (NOLOCK)
INNER JOIN dbo.STOKLAR ON ssip_stok_kod = sto_kod
WHERE ssip_tarih>=@P0 and ssip_tarih<=@P1
GROUP BY sto_reyon_kodu,sto_anagrup_kod,ssip_tarih, ssip_evrakno_seri, ssip_evrakno_sira, ssip_teslim_tarih, ssip_girdepo, ssip_stok_kod, sto_isim, ssip_belgeno,sto_kod,ssip_kapat_fl,sto_birim1_ad,sto_birim2_katsayi
ORDER BY dbo.fn_DepoIsmi(ssip_girdepo),dbo.fn_ReyonIsmi(sto_reyon_kodu),ssip_tarih