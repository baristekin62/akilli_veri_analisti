SELECT TOP 100
    COALESCE(SR.ryn_ismi, '-') AS [KATEGORÝ 1],
    COALESCE(SAG.san_isim, '-') AS [KATEGORÝ 2],
    COALESCE(SAGL.sta_isim, '-') AS [KATEGORÝ 3],
    COALESCE(SS.sktr_ismi, '-') AS [KATEGORÝ 4],
    COALESCE(SKT.KKon_ismi, '-') AS [KATEGORÝ 5],
    S.sto_kod AS [STOK KOD], 
    S.sto_isim AS [STOK ADI],
    S.sto_birim1_ad AS [BÝRÝMÝ],
    S.sto_hammadde_kodu AS [Tedarik Tipi],
    F.SatisFiyat AS [SATIÞ FÝYAT],
    ROUND(M.SatisMiktar, 2) AS [SATIS MÝKTAR],
    ROUND(T.SatisTutar, 2) AS [SATIS TUTAR],
    D.DepoMiktar AS [Maðaza Depo Miktar],
    S.sto_sat_cari_kod AS [CARÝ KODU],
    COALESCE(CH.cari_unvan1, '-') AS [CARÝ ÝSMÝ],
    P.UrunSorumlusu AS [ÜR. SORUMLUSU]
FROM dbo.STOKLAR S WITH (NOLOCK)
LEFT JOIN STOK_REYONLARI SR WITH (NOLOCK) ON SR.ryn_kod = S.sto_reyon_kodu
LEFT JOIN STOK_ANA_GRUPLARI SAG WITH (NOLOCK) ON SAG.san_kod = S.sto_anagrup_kod
LEFT JOIN STOK_ALT_GRUPLARI SAGL WITH (NOLOCK) ON SAGL.sta_kod = S.sto_altgrup_kod
LEFT JOIN STOK_SEKTORLERI SS WITH (NOLOCK) ON SS.sktr_kod = S.sto_sektor_kodu
LEFT JOIN STOK_KALITE_KONTROL_TANIMLARI SKT WITH (NOLOCK) ON SKT.KKon_kod = S.sto_kalkon_kodu
LEFT JOIN CARI_HESAPLAR CH WITH (NOLOCK) ON CH.cari_kod = S.sto_sat_cari_kod
CROSS APPLY (SELECT dbo.fn_StokSatisFiyati(S.sto_kod, 1, @unit, 0) AS SatisFiyat) F
CROSS APPLY (SELECT dbo.bt_SatisMiktar(S.sto_kod, @unit, @P0, @P1) AS SatisMiktar) M
CROSS APPLY (SELECT dbo.bt_SatisTutar(S.sto_kod, @unit, @P0, @P1) AS SatisTutar) T
CROSS APPLY (SELECT dbo.fn_DepodakiMiktar(S.sto_kod, @unit, GETDATE()) AS DepoMiktar) D
CROSS APPLY (SELECT dbo.fn_PersFullName(1, S.sto_urun_sorkod) AS UrunSorumlusu) P
WHERE M.SatisMiktar <> 0
AND S.sto_isim NOT LIKE 'OZEN GROSS ALISVERIS POSETI%'
ORDER BY M.SatisMiktar DESC;
