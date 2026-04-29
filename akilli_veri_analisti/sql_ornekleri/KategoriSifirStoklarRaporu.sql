SELECT   
ISNULL(ryn_ismi,'') as [Reyon],
ISNULL(san_isim,'') as [Ana Grup],
ISNULL(sta_isim,'') as [Alt Grup],
sto_kod as [Stok Kodu],
sto_isim as [Stok Adý],
case when sdp_depo_no=101 then 'Ataevler' when sdp_depo_no=102 then 'Erikli' when sdp_depo_no=103 then 'Kütahya' when sdp_depo_no=104 then 'Ýhsaniye' when sdp_depo_no=10 then 'Gülbahçe' else '' end as [Depo],
---ATAEVLER---
case when sdp_depo_no=101 then ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonSatisTarihi(sto_kod, 101), 104), '') else '' end AS [ ATAEVLER SON SATIÞ TARÝHÝ],
case when sdp_depo_no=101 then ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonSatisTarihi](sto_kod, 101), GETDATE()), '') else '' end AS [ ATAEVLER HAREKETSÝZ GÜN SAYISI],
case when sdp_depo_no=101 then dbo.fn_DepodakiMiktar(sto_kod,101,GETDATE()) else '' end as [ATAEVLER STOK MÝKTARI],
---ERÝKLÝ---
case when sdp_depo_no=102 then ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonSatisTarihi(sto_kod, 102), 104), '') else '' end AS [ ERÝKLÝ SON SATIÞ TARÝHÝ],
case when sdp_depo_no=102 then ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonSatisTarihi](sto_kod, 102), GETDATE()), '') else '' end AS [ ERÝKLÝ HAREKETSÝZ GÜN SAYISI],
case when sdp_depo_no=102 then dbo.fn_DepodakiMiktar(sto_kod,102,GETDATE()) else '' end as [ERÝKLÝ STOK MÝKTARI],
---KÜTAHYA---
case when sdp_depo_no=103 then ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonSatisTarihi(sto_kod, 103), 104), '') else '' end AS [ KÜTAHYA SON SATIÞ TARÝHÝ],
case when sdp_depo_no=103 then ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonSatisTarihi](sto_kod, 103), GETDATE()), '') else '' end AS [ KÜTAHYA HAREKETSÝZ GÜN SAYISI],
case when sdp_depo_no=103 then dbo.fn_DepodakiMiktar(sto_kod,103,GETDATE()) else '' end as [KÜTAHYA STOK MÝKTARI],
---ÝHSANÝYE---
case when sdp_depo_no=104 then ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonSatisTarihi(sto_kod, 104), 104), '') else '' end AS [ ÝHSANÝYE SON SATIÞ TARÝHÝ],
case when sdp_depo_no=104 then ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonSatisTarihi](sto_kod, 104), GETDATE()), '') else '' end AS [ ÝHSANÝYE HAREKETSÝZ GÜN SAYISI],
case when sdp_depo_no=104 then dbo.fn_DepodakiMiktar(sto_kod,104,GETDATE()) else '' end as [ÝHSANÝYE STOK MÝKTARI]


FROM STOKLAR WITH(NOLOCK)
LEFT JOIN STOK_REYONLARI ON ryn_kod=sto_reyon_kodu
LEFT JOIN STOK_ANA_GRUPLARI ON san_kod=sto_anagrup_kod
LEFT JOIN STOK_ALT_GRUPLARI ON sta_kod=sto_altgrup_kod
LEFT JOIN STOK_DEPO_DETAYLARI ON sto_kod=sdp_depo_kod
where --dbo.fn_DepodakiMiktar(sto_kod,@unit,GETDATE())=0
ryn_ismi not like 'ODUL KART' AND ryn_ismi not like 'STOK YOK' AND ryn_ismi not like 'TICARI SARF' and sdp_sipdursun=0 
ORDER BY 1,2,3,5