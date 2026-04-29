WITH StokVerisi AS (
    SELECT 
        sto_kod,
        sto_isim,
        ISNULL(sto_hammadde_kodu, '-') AS [Sipariþ Türü],
        sto_reyon_kodu,
        sto_anagrup_kod,
        sto_altgrup_kod,
        sto_sektor_kodu
    FROM STOKLAR
    WHERE (sto_anagrup_kod IS NULL OR sto_anagrup_kod <> '200.30')
      AND sto_isim NOT LIKE 'SRF.%'
      AND sto_isim NOT LIKE 'TCR.%'
      AND sto_isim NOT LIKE 'KDV%' 
      AND sto_isim NOT LIKE 'X.EURO PALET %18 KDV'
      AND sto_isim NOT LIKE 'X.TCR.PLASTIK PALET'
),
FonksiyonVerisi AS (
    SELECT 
        s.sto_kod,
        dbo.fn_AHZ_SonAlisTarihi(s.sto_kod, @unit) AS SonAlisTarihi,
        dbo.fn_AHZ_SonSatisTarihi(s.sto_kod, @unit) AS SonSatisTarihi,
        dbo.bt_21GunlukSatis(s.sto_kod, @unit, GETDATE()) AS Satis21Gun,
        dbo.fn_DepodakiMiktar(s.sto_kod, @unit, GETDATE()) AS DepoMiktar,
        dbo.fn_StokSatisFiyati(s.sto_kod, '1', '', '') AS SatisFiyat
    FROM STOKLAR s
)
SELECT  
    dbo.fn_DepoIsmi(@unit) AS [DEPO ADI],
    s.sto_kod AS [Stok Kodu],
    s.sto_isim AS [Stok Adý],
    s.[Sipariþ Türü],
    ISNULL(ryn_ismi, '-') AS [Reyon Adý],
    ISNULL(san_isim, '-') AS [Ana Grup Adý],
    ISNULL(sta_isim, '-') AS [Alt Grup Adý],
    ISNULL(sktr_ismi, '-') AS [Sektör Adý],
    ISNULL(CONVERT(VARCHAR, f.SonAlisTarihi, 104), '') AS [SON ALIÞ TARÝHÝ],
    ISNULL(CONVERT(VARCHAR, f.SonSatisTarihi, 104), '') AS [SON SATIÞ TARÝHÝ],
    f.Satis21Gun AS [21 Günlük Satýþý],
    f.DepoMiktar AS [Depo Miktarý],
    ISNULL((f.DepoMiktar * 21) / NULLIF(f.Satis21Gun, 0), 0) AS [Kaç Günde Satar],
--ROUND((f.SatisFiyat * f.DepoMiktar), 2) AS [ENVANTER DEÐERÝ],
    CASE 
        WHEN f.Satis21Gun = 0 AND f.DepoMiktar > 0 THEN 'Ürün Rafta Olmayabilir ya da Stok Hatalý' 
        WHEN f.Satis21Gun > f.DepoMiktar AND f.DepoMiktar >= 0 THEN 'Sipariþ Oluþturulmalý.'
        WHEN f.DepoMiktar < 0 THEN 'Stok Miktarýný Kontrol Ettir.'
        WHEN f.Satis21Gun = 0 AND f.DepoMiktar = 0 THEN 'Ürün Olmadýðýndan Satmamýþ Olabilir.'
        WHEN 21 / NULLIF(f.Satis21Gun, 0) > 21 / NULLIF(f.DepoMiktar, 0) THEN 'SDG Yüksek'
        ELSE ''
    END AS [SÝSTEM YORUMU]
FROM StokVerisi s
LEFT JOIN FonksiyonVerisi f ON s.sto_kod = f.sto_kod
LEFT JOIN STOK_REYONLARI ON s.sto_reyon_kodu = ryn_kod
LEFT JOIN STOK_ANA_GRUPLARI ON s.sto_anagrup_kod = san_kod
LEFT JOIN STOK_ALT_GRUPLARI ON s.sto_altgrup_kod = sta_kod
LEFT JOIN STOK_SEKTORLERI ON s.sto_sektor_kodu = sktr_kod
LEFT JOIN STOK_DEPO_DETAYLARI ON s.sto_kod= sdp_depo_kod AND sdp_depo_no=@unit
ORDER BY ryn_ismi, san_isim, sta_isim, sktr_ismi, s.sto_isim;
