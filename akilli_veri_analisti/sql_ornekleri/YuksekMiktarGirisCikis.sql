SELECT convert(varchar(max),sth_tarih,104) as [TARÝH]
,sth_evrakno_seri+'-'+convert(varchar(max) ,sth_evrakno_sira,2) AS [EVRAK NO]
,sto_kod AS [STOK KOD]
,sto_isim AS [STOK ADI]
,case when sth_tip in (1,2) then dbo.fn_DepoIsmi(sth_cikis_depo_no) else '' end AS [ÇIKIÞ DEPO]
,case when sth_tip in (0,2) then dbo.fn_DepoIsmi(sth_giris_depo_no) else '' end AS [GÝRÝÞ DEPO]
,round(sth_miktar,2)  AS [MÝKTAR]
,sto_birim1_ad as [BÝRÝM1]
,dbo.fn_CarininIsminiBul('',sth_cari_kodu) as [CARÝ ADI]
,CASE 
        WHEN sth_evraktip = 0 THEN 'Depo Çýkýþ Fiþi'
        WHEN sth_evraktip = 1 THEN 'Çýkýþ Ýrsaliyesi'
        WHEN sth_evraktip = 2 THEN 'Depo Transfer Fiþi'
        WHEN sth_evraktip = 3 THEN 'Giriþ Faturasý'
        WHEN sth_evraktip = 4 THEN 'Çýkýþ Faturasý'
        WHEN sth_evraktip = 5 THEN 'Stoklara Ýthalat Masraf Yansýtma Dekontu'
        WHEN sth_evraktip = 6 THEN 'Stok Virman Fiþi'
        WHEN sth_evraktip = 7 THEN 'Üretim Fiþi'
        WHEN sth_evraktip = 8 THEN 'Ýlave Enflasyon Maliyet Fiþi'
        WHEN sth_evraktip = 9 THEN 'Stoklara Ýlave Maliyet Yedirme Fiþi'
        WHEN sth_evraktip = 10 THEN 'Antrepolardan Mal Millileþtirme Fiþi'
        WHEN sth_evraktip = 11 THEN 'Antrepolar Arasý Transfer Fiþi'
        WHEN sth_evraktip = 12 THEN 'Depo Giriþ Fiþi'
        WHEN sth_evraktip = 13 THEN 'Giriþ Ýrsaliyesi'
        WHEN sth_evraktip = 14 THEN 'Fason Giriþ Çýkýþ Fiþi'
        WHEN sth_evraktip = 15 THEN 'Depolar Arasý Satýþ Fiþi'
        WHEN sth_evraktip = 16 THEN 'Stok Gider Pusulasý Fiþi'
        WHEN sth_evraktip = 17 THEN 'Depolar Arasý Nakliye Fiþi'
        WHEN sth_evraktip = 18 THEN 'Demirbaþa Virman Dekontu'
        ELSE 'Bilinmeyen Evrak Tipi'
    END AS [EVRAK TÝPÝ]
FROM STOK_HAREKETLERI WITH (NOLOCK)
LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod=sth_stok_kod

where sth_miktar>1000 and 
sto_isim NOT LIKE 'OZEN GROSS ALI%%' 
AND sto_isim NOT LIKE 'SRF.%%' 
AND sth_evraktip <> 12 
and sth_tarih>=@P0
and sth_tarih<=@P1
order by sth_miktar desc;