SELECT   TOP (100) PERCENT
ISNULL(STOK_REYONLARI.ryn_ismi,'-') AS [KATEGORÝ 1] /* KATEGORÝ 1 */ ,
ISNULL(STOK_ANA_GRUPLARI.san_isim,'-') AS [KATEGORÝ 2] /* ANA GRUP ÝSMÝ */ ,
ISNULL(STOK_ALT_GRUPLARI.sta_isim,'-') AS [KATEGORÝ 3] /* ALT GRUP ÝSMÝ */ ,
ISNULL(STOK_SEKTORLERI.sktr_ismi,'-') AS [KATEGORÝ 4] /* KATEGORÝ 4 */ ,
ISNULL(STOK_KALITE_KONTROL_TANIMLARI.KKon_ismi,'-') AS [KATEGORÝ 5] /* KATEGORÝ 1 */ ,sto_kod AS [STOK KOD], 
sto_isim AS [STOK ADI],
sto_birim1_ad AS [BÝRÝMÝ] /* BÝRÝM1 ADI */ ,
sto_hammadde_kodu AS [Tedarik Tipi] /* TEDARÝK TÝPÝ */ ,
dbo.fn_StokSatisFiyati(sto_kod, 1,@unit, 0) AS [SATIÞ FÝYAT], 
dbo.bt_SatisMiktar(sto_kod,@unit,@P0,@P1) as [SATIS MÝKTAR],
dbo.bt_SatisTutar(sto_kod,@unit,@P0,@P1) as [SATIS TUTAR],
dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()) AS [Maðaza Depo Miktar],
sto_sat_cari_kod AS [CARÝ KODU] /* CARÝ KODU */ ,
ISNULL(CARI_HESAPLAR.cari_unvan1,'-') AS [CARÝ ÝSMÝ] /* CARÝ ÝSMÝ */ ,
dbo.fn_PersFullName(1,sto_urun_sorkod) AS [ÜR. SORUMLUSU] /* ÜRÜN SORUMLUSU ÝSMÝ */ 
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
where dbo.bt_SatisMiktar(sto_kod,@unit,@P0,@P1)<>0
ORDER BY 1,2,3,4,5,6
