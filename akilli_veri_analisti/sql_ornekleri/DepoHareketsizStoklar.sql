SELECT 
        ryn_ismi AS [REYON ADI],
        san_isim AS [ANA GRUP ADI],
        sta_isim AS [ALT GRUP ADI],
        sktr_ismi AS [SEKTÖR ADI],
        sto_kod AS [STOK KOD],
        sto_isim AS [STOK ADI],
        ISNULL(
    CONVERT(VARCHAR(10),
        COALESCE(
            dbo.fn_AHZ_SonAlisTarihi(sto_kod, 5),
            dbo.fn_AHZ_SonAlisTarihi(sto_kod, 10)
        ),
    104),
'') AS [SON ALIÞ TARÝHÝ],
        ROUND(
    dbo.fn_DepodakiMiktar(
        sto_kod,
        CASE
            WHEN dbo.fn_AHZ_SonAlisTarihi(sto_kod, 5) IS NOT NULL THEN 5
            WHEN dbo.fn_AHZ_SonAlisTarihi(sto_kod, 10) IS NOT NULL THEN 10
        END,
        COALESCE(
            dbo.fn_AHZ_SonAlisTarihi(sto_kod, 5),
            dbo.fn_AHZ_SonAlisTarihi(sto_kod, 10)
        ) - 1
    ),
2) AS [SON ALIÞ TARÝHÝNDEN ÖNCEKÝ STOK],

ISNULL(
    CONVERT(VARCHAR(10),
        COALESCE(
            dbo.fn_AHZ_SonTransferTarihi(sto_kod, 5),
            dbo.fn_AHZ_SonTransferTarihi(sto_kod, 10)
        ),
    104),
'') AS [SON TRANSFER TARÝHÝ],

ISNULL(
    DATEDIFF(
        DAY,
        COALESCE(
            dbo.fn_AHZ_SonTransferTarihi(sto_kod, 5),
            dbo.fn_AHZ_SonTransferTarihi(sto_kod, 10)
        ),
        GETDATE()
    ),
'') AS [HAREKETSÝZ GÜN SAYISI],
        ROUND(dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()),2) AS [GÜLBAHÇE DEPO STOK],
        ROUND(dbo.fn_DepodakiMiktar(sto_kod, 5, GETDATE()),2) AS [SAMANLI DEPO STOK],
          ROUND(dbo.fn_DepodakiMiktar(sto_kod, 11, GETDATE()),2) AS [GÜLBAHÇE ÝADE DEPO STOK],
        ROUND(dbo.fn_DepodakiMiktar(sto_kod, 6, GETDATE()),2) AS [SAMANLI ÝADE DEPO STOK],
		ROUND(dbo.fn_DepodakiMiktar(sto_kod, 101, GETDATE()),2) AS [ATAEVLER STOK],
		ROUND(dbo.fn_DepodakiMiktar(sto_kod, 102, GETDATE()),2) AS [ERÝKLÝ STOK],
		ROUND(dbo.fn_DepodakiMiktar(sto_kod, 103, GETDATE()),2) AS [KÜTAHYA STOK],
		ROUND(dbo.fn_DepodakiMiktar(sto_kod, 104, GETDATE()),2) AS [ÝHSANÝYE STOK],
		ROUND(dbo.fn_DepodakiMiktar(sto_kod, 105, GETDATE()),2) AS [ÝNEGÖL STOK],
       --dbo.fn_StokSatisFiyati("STOKLAR"."sto_kod", '1', '', '') AS [SATIÞ FÝYATI],
       -- ROUND(((dbo.fn_StokSatisFiyati("STOKLAR"."sto_kod", '1', '', '')) * (dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()))),2) AS [ENVANTER DEÐERÝ],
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
        ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonTransferTarihi](sto_kod, 10), GETDATE()), '') >= 15 
		AND ROUND(dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()),2)>0
        AND ryn_ismi NOT LIKE 'ODUL KART' 
        AND ryn_ismi NOT LIKE 'STOK YOK' 
        AND san_isim NOT LIKE 'MANAV'
	and sktr_kod not like '100.20.60.10' AND sto_kod not like '2050000175473' 
    AND sto_kod not like '2050000274268' 
    AND sto_kod not like '205001' 
    AND sto_kod not like '205002' 
    AND sto_kod not like '205003' 
    AND sto_kod not like '2200000933416' 
    AND sto_kod not like '8697417891547'
	AND sdp_Pasif_fl=0 and sdp_depo_no=10
    ORDER BY 
      ISNULL(DATEDIFF(DAY, [dbo].[fn_AHZ_SonTransferTarihi](sto_kod,10), GETDATE()), '') DESC,
        ryn_ismi asc,
        san_isim asc,
        sta_isim asc,
        sktr_ismi asc;