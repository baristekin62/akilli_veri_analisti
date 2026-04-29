--Recommended by  Made in By Barýþ Tekin ©

SELECT   TOP (100) PERCENT
ISNULL(STOK_REYONLARI.ryn_ismi,'-') AS [KATEGORÝ 1] /* KATEGORÝ 1 */ ,
ISNULL(STOK_ANA_GRUPLARI.san_isim,'-') AS [KATEGORÝ 2] /* ANA GRUP ÝSMÝ */ ,
ISNULL(STOK_ALT_GRUPLARI.sta_isim,'-') AS [KATEGORÝ 3] /* ALT GRUP ÝSMÝ */ ,
ISNULL(STOK_SEKTORLERI.sktr_ismi,'-') AS [KATEGORÝ 4] /* KATEGORÝ 4 */ ,
sto_kod AS [STOK KOD], 
sto_isim AS [STOK ADI],
dbo.bt_SatisMiktar(sto_kod,101,@P0,@P1) as [ATAEVLER SATIS MÝKTAR],
dbo.bt_SatisTutar(sto_kod,101,@P0,@P1) as [ATAEVLER SATIS TUTAR],
dbo.bt_SatisMiktar(sto_kod,102,@P0,@P1) as [ERÝKLÝ SATIS MÝKTAR],
dbo.bt_SatisTutar(sto_kod,102,@P0,@P1) as [ERÝKLÝ SATIS TUTAR],
dbo.bt_SatisMiktar(sto_kod,103,@P0,@P1) as [KÜTAHYA SATIS MÝKTAR],
dbo.bt_SatisTutar(sto_kod,103,@P0,@P1) as [KÜTAHYA SATIS TUTAR],
dbo.bt_SatisMiktar(sto_kod,104,@P0,@P1) as [ÝHSANÝYE SATIS MÝKTAR],
dbo.bt_SatisTutar(sto_kod,104,@P0,@P1) as [ÝHSANÝYE SATIS TUTAR],
dbo.bt_SatisMiktar(sto_kod,105,@P0,@P1) as [ÝNEGÖL SATIS MÝKTAR],
dbo.bt_SatisTutar(sto_kod,105,@P0,@P1) as [ÝNEGÖL SATIS TUTAR]
FROM     dbo.STOKLAR WITH (NOLOCK)
LEFT OUTER JOIN STOK_KATEGORILERI STOK_KATEGORILERI ON
(STOK_KATEGORILERI.ktg_kod = sto_kategori_kodu)
LEFT OUTER JOIN STOK_ANA_GRUPLARI STOK_ANA_GRUPLARI ON
(STOK_ANA_GRUPLARI.san_kod = sto_anagrup_kod)
LEFT OUTER JOIN STOK_ALT_GRUPLARI STOK_ALT_GRUPLARI ON
(STOK_ALT_GRUPLARI.sta_kod = sto_altgrup_kod)
LEFT OUTER JOIN STOK_REYONLARI STOK_REYONLARI ON
(STOK_REYONLARI.ryn_kod = sto_reyon_kodu)
LEFT OUTER JOIN STOK_SEKTORLERI STOK_SEKTORLERI ON
(STOK_SEKTORLERI.sktr_kod = sto_sektor_kodu)
ORDER BY sto_isim