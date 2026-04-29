WITH SatisVerileri AS (
    SELECT 
        sto_kod,
        ROUND(dbo.bt_SatisMiktar(sto_kod, @unit, @P0, @P1), 2) AS SATIS_MIKTAR,
        ROUND(dbo.bt_SatisTutar(sto_kod, @unit, @P0, @P1), 2) AS SATIS_TUTAR
    FROM dbo.STOKLAR WITH (NOLOCK)
    WHERE dbo.bt_SatisMiktar(sto_kod, @unit, @P0, @P1) <> 0
)
SELECT TOP 100
    ISNULL(STOK_REYONLARI.ryn_ismi, '-') AS [KATEGORÝ 1],
    ISNULL(STOK_ANA_GRUPLARI.san_isim, '-') AS [KATEGORÝ 2],
    ISNULL(STOK_ALT_GRUPLARI.sta_isim, '-') AS [KATEGORÝ 3],
    ISNULL(STOK_SEKTORLERI.sktr_ismi, '-') AS [KATEGORÝ 4],
    ISNULL(STOK_KALITE_KONTROL_TANIMLARI.KKon_ismi, '-') AS [KATEGORÝ 5],
    SatisVerileri.sto_kod AS [STOK KOD], 
    sto_isim AS [STOK ADI],
    sto_birim1_ad AS [BÝRÝMÝ],
    sto_hammadde_kodu AS [Tedarik Tipi],
    dbo.fn_StokSatisFiyati(STOKLAR.sto_kod, 1, @unit, 0) AS [SATIÞ FÝYAT], 
    SatisVerileri.SATIS_MIKTAR,
    SatisVerileri.SATIS_TUTAR,
    dbo.fn_DepodakiMiktar(STOKLAR.sto_kod, @unit, GETDATE()) AS [Maðaza Depo Miktar],
    sto_sat_cari_kod AS [CARÝ KODU],
    ISNULL(CARI_HESAPLAR.cari_unvan1, '-') AS [CARÝ ÝSMÝ],
    dbo.fn_PersFullName(1, sto_urun_sorkod) AS [ÜR. SORUMLUSU]
FROM SatisVerileri
JOIN dbo.STOKLAR WITH (NOLOCK) ON STOKLAR.sto_kod = SatisVerileri.sto_kod
LEFT JOIN STOK_REYONLARI WITH (NOLOCK) ON STOK_REYONLARI.ryn_kod = sto_reyon_kodu
LEFT JOIN STOK_ANA_GRUPLARI WITH (NOLOCK) ON STOK_ANA_GRUPLARI.san_kod = sto_anagrup_kod
LEFT JOIN STOK_ALT_GRUPLARI WITH (NOLOCK) ON STOK_ALT_GRUPLARI.sta_kod = sto_altgrup_kod
LEFT JOIN STOK_SEKTORLERI WITH (NOLOCK) ON STOK_SEKTORLERI.sktr_kod = sto_sektor_kodu
LEFT JOIN STOK_KALITE_KONTROL_TANIMLARI WITH (NOLOCK) ON STOK_KALITE_KONTROL_TANIMLARI.KKon_kod = sto_kalkon_kodu
LEFT JOIN dbo.CARI_HESAPLAR WITH (NOLOCK) ON CARI_HESAPLAR.cari_kod = sto_sat_cari_kod
ORDER BY SatisVerileri.SATIS_TUTAR DESC;
