SELECT   TOP (100) PERCENT 
ISNULL(STOK_REYONLARI.ryn_ismi,'-') AS [KATEGORÝ 1] /* KATEGORÝ 1 */ ,
ISNULL(STOK_ANA_GRUPLARI.san_isim,'-') AS [KATEGORÝ 2] /* ANA GRUP ÝSMÝ */ ,
ISNULL(STOK_ALT_GRUPLARI.sta_isim,'-') AS [KATEGORÝ 3] /* ALT GRUP ÝSMÝ */ ,
ISNULL(STOK_SEKTORLERI.sktr_ismi,'-') AS [KATEGORÝ 4] /* KATEGORÝ 4 */ ,
ISNULL(STOK_KALITE_KONTROL_TANIMLARI.KKon_ismi,'-') AS [KATEGORÝ 5] /* KATEGORÝ 1 */ ,
dbo.fn_PersFullName(1,sto_urun_sorkod) AS [msg_S_0017] /* ÜRÜN SORUMLUSU ÝSMÝ */ ,
sto_kod AS [STOK KODU], 
sto_isim AS [STOK ADI],
       
dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()) AS [Gülbahçe Ana Depo],
dbo.fn_DepodakiMiktar(sto_kod, 11, GETDATE()) AS [Gülbahçe Ýade Depo],
dbo.fn_DepodakiMiktar(sto_kod, 5, GETDATE()) AS [Samanlý Ana Depo],
dbo.fn_DepodakiMiktar(sto_kod, 6, GETDATE()) AS [Samanlý Ýade Depo],


dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 5, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 6, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 11, GETDATE()) 
AS [Toplam MÝKTAR], 


--sto_sat_cari_kod AS [CARÝ KODU] /* CARÝ KODU */ ,

--ISNULL(CARI_HESAPLAR.cari_unvan1,'-') AS [CARÝ ÝSMÝ] /* CARÝ ÝSMÝ */ ,



sto_hammadde_kodu AS [Tedarik Tipi] 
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

LEFT OUTER JOIN STOK_KALITE_KONTROL_TANIMLARI STOK_KALITE_KONTROL_TANIMLARI ON
(STOK_KALITE_KONTROL_TANIMLARI.KKon_kod = sto_kalkon_kodu)

LEFT OUTER JOIN STOK_MARKALARI STOK_MARKALARI ON
(STOK_MARKALARI.mrk_kod = sto_marka_kodu)
LEFT OUTER JOIN dbo.CARI_HESAPLAR CARI_HESAPLAR ON
(CARI_HESAPLAR.cari_kod = sto_sat_cari_kod)

ORDER BY sto_isim
