SELECT   TOP (100) PERCENT
ISNULL(STOK_REYONLARI.ryn_ismi,'-') AS [KATEGORÝ 1] /* KATEGORÝ 1 */ ,
ISNULL(STOK_ANA_GRUPLARI.san_isim,'-') AS [KATEGORÝ 2] /* ANA GRUP ÝSMÝ */ ,
ISNULL(STOK_ALT_GRUPLARI.sta_isim,'-') AS [KATEGORÝ 3] /* ALT GRUP ÝSMÝ */ ,
ISNULL(STOK_SEKTORLERI.sktr_ismi,'-') AS [KATEGORÝ 4] /* KATEGORÝ 4 */ ,
ISNULL(STOK_KALITE_KONTROL_TANIMLARI.KKon_ismi,'-') AS [KATEGORÝ 5] /* KATEGORÝ 1 */ ,sto_kod AS [STOK KOD], 
sto_isim AS [STOK ADI],
sto_birim1_ad AS [BÝRÝM 1] /* BÝRÝM1 ADI */ ,
sto_birim2_ad AS [BÝRÝM 2],
case when (sto_birim2_katsayi*-1)<0 then 0 else sto_birim2_katsayi*-1 end as [KOLÝ ÝÇÝ MÝKTARI],
dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()) as [Stok Miktarý],
sdp_yerkodu AS [Tedarik Tipi] /* TEDARÝK TÝPÝ */ ,
dbo.fn_StokSatisFiyati(sto_kod, 1,@unit, 0) AS [SATIÞ FÝYAT], 
case when sdp_sipdursun=0 then 'Sipariþe Açýk' else 'Sipariþe Kapalý' end as [Sipariþ Durumu],
case when sdp_malkabuldursun=0 then 'Mal Kabule Açýk' else 'Mal Kabule Kapalý' end as [Mal Kabul Durumu],
case when sdp_Pasif_fl=0 then 'Aktif' else 'Pasif' end as [Aktif/Pasif],
sdp_sat_cari_kod AS [CARÝ KODU] /* CARÝ KODU */ ,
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
LEFT OUTER JOIN STOK_DEPO_DETAYLARI ON sto_kod=sdp_depo_kod
LEFT OUTER JOIN dbo.CARI_HESAPLAR CARI_HESAPLAR ON
(CARI_HESAPLAR.cari_kod = sdp_sat_cari_kod)

where sdp_depo_no=@unit and ryn_ismi not like 'TICARI SARF' AND ryn_ismi not like 'STOK YOK' and sktr_kod not like '100.20.60.10'
ORDER BY 1,2,3,4,5,6
