WITH MalKabulTarihleri AS (
    SELECT 
        sth_sip_uid,
        MAX(sth_tarih) AS mal_kabul_tarihi
    FROM 
        STOK_HAREKETLERI WITH (NOLOCK)
    WHERE 
        sth_evraktip IN (3,13) 
        AND sth_tip = 0 
        AND sth_cins = 0
    GROUP BY 
        sth_sip_uid
),

Kategori As(

  select sto_reyon_kodu from STOKLAR WITH(NOLOCK)) 

SELECT 

    Case When sip_kapat_fl=0 then 'Açýk' when sip_kapat_fl=1 then 'Kapalý' else '' end AS 'Sipariþ Durumu',
    CONVERT(varchar(10), sip_tarih, 104) AS 'Sipariþ Tarihi',
    CONVERT(varchar(10), mkt.mal_kabul_tarihi, 104) AS 'Mal Kabul Tarihi',
    CASE 
        WHEN mkt.mal_kabul_tarihi IS NOT NULL 
        THEN DATEDIFF(day, sip_tarih, mkt.mal_kabul_tarihi)
        ELSE DATEDIFF(day, sip_tarih, GETDATE())
    END AS 'Bekleyen Gün',
    sip_evrakno_seri + ' - ' + CONVERT(varchar(10), sip_evrakno_sira) AS 'Evrak No',
    sto_kod AS 'Stok Kod',
    sto_isim AS 'Stok Ýsim',
    dbo.fn_CarininIsminiBul('', sip_musteri_kod) AS 'Cari Adý',
    sip_miktar AS 'Sipariþ Miktari',
    sip_teslim_miktar AS 'Teslim Edilen Miktar',
    (sip_miktar - sip_teslim_miktar) AS 'Kalan Miktar',
    dbo.fn_DepoIsmi(sip_depono) AS 'Sipariþ Depo',
    CASE 
        WHEN sip_miktar = sip_teslim_miktar THEN 'Sipariþ Karþýlanmýþtýr' 
        WHEN sip_miktar > sip_teslim_miktar THEN 'Tamamlanmayan Miktar Var' 
        WHEN sip_miktar < sip_teslim_miktar THEN 'Sipariþten Fazla Miktar Gelmiþ'  
        ELSE '' 
    END AS 'Sipariþ Durumu',
    CASE 
        WHEN mkt.mal_kabul_tarihi IS NULL THEN 'Mal Kabul Bekliyor'
        ELSE 'Mal Kabul Yapýldý'
    END AS 'Mal Kabul Durumu',
    dbo.fn_KullaniciUzunAdi(sip_create_user) AS [KAYIT EDEN]
FROM 
    SIPARISLER s WITH (NOLOCK)
    LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod = s.sip_stok_kod
    LEFT JOIN MalKabulTarihleri mkt ON s.sip_Guid = mkt.sth_sip_uid
WHERE 
    s.sip_tarih BETWEEN '20260101' AND '20261231' 
    AND s.sip_depono = 10 
    AND s.sip_tip = 1 
    AND s.sip_cins = 0

ORDER BY 
    CASE WHEN mkt.mal_kabul_tarihi IS NULL THEN 0 ELSE 1 END, 
    s.sip_tarih ASC, 
    sto_isim ASC;