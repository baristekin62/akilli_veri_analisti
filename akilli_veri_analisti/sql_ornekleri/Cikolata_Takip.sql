SELECT
CONVERT(VARCHAR(MAX),sth_tarih,104) as TARIH,
sth_stok_kod as KOD,
sto_isim as ADI,
case when sth_giris_depo_no=101 then 'ATAEVLER'
when sth_giris_depo_no=102 then 'ERIKLI'
when sth_giris_depo_no=103 then 'KUTAHYA'
when sth_giris_depo_no=104 then 'IHSANIYE'
when sth_giris_depo_no=105 then 'INEGOL'
when sth_giris_depo_no=5 then 'SAMANLI' else 'Diğer' end as GIRIS_DEPO,
(sth_miktar) as MIKTAR,
dbo.fn_CarininIsminiBul('',sth_cari_kodu)

FROM STOK_HAREKETLERI JOIN STOKLAR ON sto_kod=sth_stok_kod 
where sth_tip=0 
and sth_cins=0  
and sth_evraktip in (3,13) 
and sto_kategori_kodu in ('100.10.10.20.1.1','100.10.10.20.1.2','100.10.10.20.1.3')
and sth_tarih >=@P0 and sth_tarih<@P1
order by sth_tarih,sth_giris_depo_no asc;