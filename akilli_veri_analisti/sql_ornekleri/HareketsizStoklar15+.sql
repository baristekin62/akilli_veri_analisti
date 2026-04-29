SELECT 
        dbo.fn_DepoIsmi(@unit) as [MAGAZA],
        ryn_ismi AS [REYON ADI],
        san_isim AS [ANA GRUP ADI],
        sta_isim AS [ALT GRUP ADI],
        sktr_ismi AS [SEKTÖR ADI],
        sto_kod AS [STOK KOD],
        sto_isim AS [STOK ADI],
        ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonAlisTarihi2(sto_kod, @unit), 104), '') AS [SON ALIÞ TARÝHÝ],
        ROUND(dbo.fn_DepodakiMiktar(sto_kod, @unit, [dbo].[fn_AHZ_SonAlisTarihi2](sto_kod, @unit) - 1),2) AS [SON ALIÞ TARÝHÝNDEN ÖNCEKÝ STOK],
        ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonSatisTarihi(sto_kod, @unit), 104), '') AS [SON SATIÞ TARÝHÝ],
        ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonSatisTarihi](sto_kod, @unit), GETDATE()), '') AS [HAREKETSÝZ GÜN SAYISI],
        ROUND(dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()),2) AS [MAÐAZA STOK],
       dbo.fn_StokSatisFiyati("STOKLAR"."sto_kod", '1', '', '') AS [SATIÞ FÝYATI],
        ROUND(((dbo.fn_StokSatisFiyati("STOKLAR"."sto_kod", '1', '', '')) * (dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()))),2) AS [ENVANTER DEÐERÝ],
        ISNULL((cari_per_adi + ' ' + cari_per_soyadi), 'TANIMSIZ SORUMLU') AS [ÜRÜN SORUMLUSU]
    FROM 
        STOKLAR WITH(NOLOCK)
    LEFT JOIN 
        CARI_PERSONEL_TANIMLARI WITH(NOLOCK) ON cari_per_kod = sto_urun_sorkod
    LEFT JOIN 
        STOK_ANA_GRUPLARI WITH(NOLOCK) ON san_kod = sto_anagrup_kod
    LEFT JOIN 
        STOK_REYONLARI WITH(NOLOCK) ON ryn_kod = sto_reyon_kodu
    LEFT JOIN 
        STOK_ALT_GRUPLARI WITH(NOLOCK) ON sta_kod = sto_altgrup_kod
    LEFT JOIN 
        STOK_SEKTORLERI WITH(NOLOCK) ON sktr_kod = sto_sektor_kodu
    LEFT JOIN 
        CARI_HESAPLAR WITH(NOLOCK) ON sto_sat_cari_kod = cari_kod
		LEFT JOIN STOK_DEPO_DETAYLARI WITH (NOLOCK) ON sdp_depo_kod=sto_kod
    WHERE 
        ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonSatisTarihi](sto_kod, @unit), GETDATE()-1), '') >= 15 
        AND ryn_ismi NOT LIKE 'ODUL KART' 
        AND ryn_ismi NOT LIKE 'STOK YOK' 
        AND san_isim NOT LIKE 'MANAV'
	    and sktr_kod not like '100.20.60.10'
	    and sdp_depo_no=@unit
        and sdp_Pasif_fl=0
    ORDER BY 
        ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonSatisTarihi](sto_kod, @unit), GETDATE()), '') DESC,
        ryn_ismi asc,
        san_isim asc,
        sta_isim asc,
        sktr_ismi asc;
		