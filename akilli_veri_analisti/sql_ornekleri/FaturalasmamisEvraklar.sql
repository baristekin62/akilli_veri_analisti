SELECT
        CONVERT(VARCHAR(MAX), sth_tarih, 104) AS [ÝRSALÝYE TARÝHÝ], 
		case when sth_tip=0 then dbo.fn_DepoIsmi(sth_giris_depo_no) when sth_tip=1 then dbo.fn_DepoIsmi(sth_cikis_depo_no) else '' end [DEPO ADI],
        (sth_evrakno_seri) + ' - ' + CONVERT(VARCHAR(20), sth_evrakno_sira) AS [ÝRSALÝYE SERÝ SIRA NO],
		sth_stok_kod as [Stok Kodu],
		dbo.fn_StokIsmi(sth_stok_kod) as [Stok Adý],
ROUND((sth_miktar),2) as [Miktar],
        sth_cari_kodu AS [CARÝ KODU], 
        dbo.fn_CarininIsminiBul(sth_cari_cinsi, sth_cari_kodu) AS [CARÝ ÝSMÝ],
        dbo.fn_StokHarTip(sth_tip) AS [TÝPÝ],
        dbo.fn_StokHarEvrTip(sth_evraktip) AS [EVRAK TÝPÝ],
		case when dbo.fn_KullaniciUzunAdi(sth_create_user)='BÜTÇE RAPORLAMA VE ÜRÜN ÝZLEME MÜDÜRÜ' then '' else dbo.fn_KullaniciUzunAdi(sth_create_user) end as [KAYIT EDEN]
    FROM 
        STOK_HAREKETLERI WITH (NOLOCK)
    INNER JOIN 
        CARI_HESAP_HAREKETLERI WITH (NOLOCK) ON (cha_kod = sth_cari_kodu)
    WHERE 
        sth_cins = 0 
        AND sth_tarih < DATEADD(DAY, -7, CAST(GETDATE() AS DATE)) 
        AND sth_fat_uid = '00000000-0000-0000-0000-000000000000'
AND sth_stok_kod NOT LIKE '2917015' AND sth_stok_kod NOT LIKE '2917017' AND sth_stok_kod NOT LIKE '2918001' AND sth_stok_kod NOT LIKE '2918008' AND sth_stok_kod NOT LIKE '2917015' AND sth_stok_kod NOT LIKE '2918002' 
AND sth_stok_kod NOT LIKE '2918004' 

    GROUP BY 
        sth_tarih,sth_cari_kodu, sth_cari_cinsi, sth_evraktip, sth_cins, sth_tip,  sth_evrakno_seri, sth_evrakno_sira,sth_giris_depo_no,sth_cikis_depo_no,sth_create_user,sth_stok_kod,sth_miktar
    ORDER BY 
         sth_tarih asc;