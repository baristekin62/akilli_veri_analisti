SELECT 
dbo.fn_ReyonIsmi(sto_reyon_kodu) as 'Kategori 1',
dbo.fn_AnaGrupIsmi(sto_anagrup_kod) as 'Kategori 2',
dbo.fn_AltGrupIsmi(sto_anagrup_kod,sto_altgrup_kod) as 'Kategori 3',
        CONVERT(VARCHAR(MAX), sth_tarih, 104) AS [EVRAK TARÝHÝ],
(sth_evrakno_seri +' - '+ CONVERT(varchar(max),sth_evrakno_sira)) as [Evrak No],
        cari_kod AS [CARÝ KOD],
        cari_unvan1 AS [CARÝ ADI],
        s.sto_kod AS [KOD],
        s.sto_isim AS [STOK ADI],
        s.sto_birim1_ad AS [BÝRÝM],
        CAST(ROUND(SUM(CASE WHEN sth_cikis_depo_no= @unit THEN sth_miktar ELSE 0 END), 2) AS VARCHAR(MAX)) AS [MÝKTAR],
		ISNULL(sth_aciklama,'') as [AÇIKLAMA],
dbo.fn_KullaniciUzunAdi(sth_create_user) AS [KAYIT EDEN]

    FROM 
        STOKLAR s WITH(NOLOCK)
    LEFT JOIN 
        STOK_HAREKETLERI ON sth_stok_kod = s.sto_kod
    LEFT JOIN 
        CARI_HESAPLAR ON sth_cari_kodu = cari_kod
    WHERE sth_cikis_depo_no=@unit and
        CONVERT(DATE, sth_tarih, 104) >= @P0
		AND CONVERT(DATE, sth_tarih, 104) <= @P1
        AND sth_tip = 1
        AND sth_cins = 0
        AND sth_normal_iade = 1
        AND sth_evraktip in (1,4)
    GROUP BY 
	sto_reyon_kodu,sto_anagrup_kod,sto_altgrup_kod,
        sth_tarih,
        s.sto_kod,
        s.sto_isim,
        s.sto_birim1_ad,
        cari_kod,
        cari_unvan1,
sth_create_user,
		sth_aciklama,sth_evrakno_seri,sth_evrakno_sira
		--sth_miktar
    ORDER BY 
	sth_tarih desc,
        s.sto_isim;