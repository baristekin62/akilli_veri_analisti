-- Stok hareketlerini tek seferde getiren CTE ekleyelim
WITH SiparisVerileri AS (
    SELECT 
        sip_stok_kod,
        COUNT(DISTINCT sip_tarih) AS siparis_tarih_sayisi
    FROM SIPARISLER WITH (NOLOCK)
    WHERE sip_depono = @unit
      AND sip_tarih BETWEEN @P0 AND @P1
    GROUP BY sip_stok_kod
),
StokHareketleriOzet AS (
    SELECT 
        sth_sip_uid,
        SUM(sth_miktar) as toplam_miktar,
        MIN(sth_tarih) as ilk_hareket_tarihi
    FROM STOK_HAREKETLERI WITH (NOLOCK)
    GROUP BY sth_sip_uid
)
SELECT 
    dbo.fn_ReyonIsmi(s.sto_reyon_kodu) AS 'Kategori',
    sp.sip_evrakno_seri + ' - ' + CONVERT(VARCHAR, sp.sip_evrakno_sira) AS 'Evrak No',
    CONVERT(VARCHAR, sp.sip_tarih, 104) AS 'Sipariþ Tarihi',
    sp.sip_belgeno AS 'Belge No',
    CONVERT(VARCHAR, sh.ilk_hareket_tarihi, 104) AS 'Mal Kabul Tarih',
    sp.sip_stok_kod AS 'Stok Kod',
    s.sto_isim AS 'Stok Ýsim',
    sp.sip_miktar AS 'Sipariþ Miktari',
    sh.toplam_miktar AS 'Teslim Edilen Miktar',
    (sp.sip_miktar - ISNULL(sh.toplam_miktar, 0)) AS 'Kalan Miktar',
    c.cari_kod AS 'Cari Kod',
    c.cari_unvan1 + ' ' + c.cari_unvan2 AS 'Cari Adý',
    CASE 
        WHEN sp.sip_miktar = ISNULL(sh.toplam_miktar, 0) THEN 'Sipariþ Karþýlanmýþtýr'
        WHEN sp.sip_miktar > ISNULL(sh.toplam_miktar, 0) THEN 'Tamamlanmayan Miktar Var'
        WHEN sp.sip_miktar < ISNULL(sh.toplam_miktar, 0) THEN 'Sipariþten Fazla Miktar Gelmiþ'
        ELSE ''
    END AS 'Sipariþ Durumu',
    'Normal Sipariþ' AS 'Normal/Proforma',
    CASE WHEN sp.sip_kapat_fl = 0 THEN 'Açýk' ELSE 'Kapalý' END AS 'Açýk/Kapalý',
    dbo.fn_KullaniciUzunAdi(sp.sip_create_user) AS 'KAYIT EDEN',
    dbo.fn_PersFullName(1, s.sto_urun_sorkod) AS 'Ürün Sorumlusu',
    CASE 
        WHEN sv.siparis_tarih_sayisi > 1 AND ISNULL(sh.toplam_miktar, 0) = 0 
        THEN '» FARKLI TARÝHLERDE SÝPARÝÞÝ VAR «'
        ELSE ''
    END AS 'Özel Durum'
FROM SIPARISLER sp WITH (NOLOCK)
LEFT JOIN STOKLAR s WITH (NOLOCK) ON sp.sip_stok_kod = s.sto_kod
LEFT JOIN CARI_HESAPLAR c WITH (NOLOCK) ON sp.sip_musteri_kod = c.cari_kod
LEFT JOIN SiparisVerileri sv ON sv.sip_stok_kod = sp.sip_stok_kod
LEFT JOIN StokHareketleriOzet sh ON sh.sth_sip_uid = sp.sip_Guid
WHERE sp.sip_depono = @unit
  AND sp.sip_tarih BETWEEN @P0 AND @P1
ORDER BY sp.sip_belgeno ASC, s.sto_isim ASC;







--SELECT 
--    dbo.fn_ReyonIsmi(sto_reyon_kodu) as 'Kategori',
--    sip_evrakno_seri+' - '+convert(varchar(max),sip_evrakno_sira) as 'Evrak No',
--    convert(varchar(max),sip_tarih,104) as 'Sipariþ Tarihi',
--    sip_belgeno as 'Belge No',
--    convert(varchar(max),(select top 1 sth_tarih from STOK_HAREKETLERI where sth_sip_uid=sip_Guid),104) as 'Mal Kabul Tarih',
--    sto_kod as 'Stok Kod',
--    sto_isim as 'Stok Ýsim',
--    sip_miktar as 'Sipariþ Miktari',
--    sip_teslim_miktar 'Teslim Edilen Miktar',
--    (sip_miktar-sip_teslim_miktar) as 'Kalan Miktar',
--    cari_kod As 'Cari Kod',
--    cari_unvan1+' '+cari_unvan2 as 'Cari Adý',
--    CASE 
--        WHEN sip_miktar=sip_teslim_miktar THEN 'Sipariþ Karþýlanmýþtýr' 
--        WHEN sip_miktar>sip_teslim_miktar THEN 'Tamamlanmayan Miktar Var' 
--        WHEN sip_miktar<sip_teslim_miktar THEN 'Sipariþten Fazla Miktar Gelmiþ'  
--        ELSE '' 
--    END as 'Sipariþ Durumu',
--    'Normal Sipariþ' as 'Normal/Proforma',
--    CASE WHEN sip_kapat_fl=0 THEN 'Açýk' ELSE 'Kapalý' END as 'Açýk/Kapalý',
--    dbo.fn_KullaniciUzunAdi(sip_create_user) AS 'KAYIT EDEN'
--FROM SIPARISLER WITH (NOLOCK)
--LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod=sip_stok_kod
--LEFT JOIN CARI_HESAPLAR WITH (NOLOCK) ON sip_musteri_kod=cari_kod
--WHERE sip_depono = @unit
--AND sip_tarih>=@P0 And sip_tarih<=@P1
--UNION ALL

--SELECT 
--    dbo.fn_ReyonIsmi(sto_reyon_kodu) as 'Kategori',
--    pro_evrakno_seri+' - '+convert(varchar(max),pro_evrakno_sira) as 'Evrak No',
--    convert(varchar(max),pro_tarihi,104) as 'Sipariþ Tarihi',
--    pro_belge_no as 'Belge No',
--    NULL as 'Mal Kabul Tarih',
--    sto_kod as 'Stok Kod',
--    sto_isim as 'Stok Ýsim',
--    pro_miktar as 'Sipariþ Miktari',
--    0 as 'Teslim Edilen Miktar',
--    pro_miktar as 'Kalan Miktar',
--    cari_kod As 'Cari Kod',
--    cari_unvan1+' '+cari_unvan2 as 'Cari Adý',
--    'Tamamlanmayan Miktar Var' as 'Sipariþ Durumu',
--    'Proforma Sipariþ' as 'Normal/Proforma',
--    'Açýk' as 'Açýk/Kapalý',
--    dbo.fn_KullaniciUzunAdi(pro_create_user) AS 'KAYIT EDEN'
--FROM PROFORMA_SIPARISLER WITH (NOLOCK)
--LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod=pro_stokkodu
--LEFT JOIN CARI_HESAPLAR WITH (NOLOCK) ON pro_mustkodu=cari_kod
--WHERE NOT EXISTS (
--    SELECT 1 FROM SIPARISLER WHERE SIPARISLER.sip_prosip_uid = PROFORMA_SIPARISLER.pro_Guid
--) 
--AND pro_depono = @unit
--AND  pro_tarihi>=@P0 And pro_tarihi<=@P1
--ORDER BY 'Belge No' ASC, 'Stok Ýsim' AS