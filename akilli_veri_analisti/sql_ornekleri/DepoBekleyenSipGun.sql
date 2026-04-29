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
SiparisToplamlari AS (
    SELECT 
        sip_evrakno_seri,
        sip_evrakno_sira,
        
        COUNT(*) AS kalem_sayisi,
        SUM(sip_miktar) AS toplam_siparis_miktari,
        SUM(sip_teslim_miktar) AS toplam_teslim_miktari,
        MIN(CASE WHEN sip_kapat_fl = 0 THEN 0 ELSE 1 END) AS siparis_durumu,
        MIN(sip_tarih) AS siparis_tarihi
    FROM 
        SIPARISLER WITH (NOLOCK)
    WHERE 
        sip_tarih BETWEEN @P0 AND @P1
        AND sip_depono = 10
        AND sip_tip = 1
        AND sip_cins = 0
		AND sip_stok_kod not like '2918001' and sip_stok_kod not like '2918002' and sip_stok_kod not like '2918003' and sip_stok_kod not like '2918004' and sip_stok_kod not like '2918008'
    GROUP BY 
        sip_evrakno_seri, sip_evrakno_sira, sip_belgeno
)

SELECT 
    st.sip_evrakno_seri + ' - ' + CONVERT(varchar(10), st.sip_evrakno_sira) AS 'Evrak No',
    
    CASE 
        WHEN st.siparis_durumu = 0 THEN 'Açýk' 
        WHEN st.siparis_durumu = 1 THEN 'Kapalý' 
        ELSE '' 
    END AS 'Sipariþ Durumu',
    CONVERT(varchar(10), st.siparis_tarihi, 104) AS 'Sipariþ Tarihi',
    ISNULL(CONVERT(varchar(10), MAX(mkt.mal_kabul_tarihi), 104),'-') AS 'Son Mal Kabul Tarihi',
    CASE
        WHEN MAX(mkt.mal_kabul_tarihi) IS NOT NULL 
        THEN DATEDIFF(day, st.siparis_tarihi, MAX(mkt.mal_kabul_tarihi))
        ELSE DATEDIFF(day, st.siparis_tarihi, GETDATE())
    END AS 'Bekleyen Gün',
    st.kalem_sayisi AS 'Kalem Sayýsý',
    st.toplam_siparis_miktari AS 'Toplam Sipariþ Miktarý',
    st.toplam_teslim_miktari AS 'Toplam Teslim Miktarý',
    (st.toplam_siparis_miktari - st.toplam_teslim_miktari) AS 'Toplam Kalan Miktar',
    dbo.fn_CarininIsminiBul('', MIN(s.sip_musteri_kod)) AS 'Cari Adý',
    dbo.fn_DepoIsmi(MIN(s.sip_depono)) AS 'Sipariþ Depo',
    CASE 
        WHEN st.toplam_siparis_miktari = st.toplam_teslim_miktari THEN 'Tamamlandý' 
        WHEN st.toplam_siparis_miktari > st.toplam_teslim_miktari and (st.toplam_teslim_miktari>0) THEN 'Kýsmen Tamamlandý' 
        WHEN st.toplam_siparis_miktari < st.toplam_teslim_miktari THEN 'Fazla Teslimat' 
		WHEN st.toplam_teslim_miktari = 0 then 'Teslimat Bekleniyor'
        ELSE '' 
    END AS 'Tamamlanma Durumu',
    CASE 
        WHEN COUNT(mkt.mal_kabul_tarihi) > 0 THEN 'Mal Kabul Yapýldý'
		WHEN st.toplam_teslim_miktari = 0 then 'Mal Kabul Bekliyor'
        ELSE ''
    END AS 'Mal Kabul Durumu',
    dbo.fn_KullaniciUzunAdi(MIN(s.sip_create_user)) AS [KAYIT EDEN]
FROM 
    SiparisToplamlari st
    INNER JOIN SIPARISLER s WITH (NOLOCK) ON 
        s.sip_evrakno_seri = st.sip_evrakno_seri AND 
        s.sip_evrakno_sira = st.sip_evrakno_sira
    LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod = s.sip_stok_kod
    LEFT JOIN MalKabulTarihleri mkt ON s.sip_Guid = mkt.sth_sip_uid
GROUP BY
    st.siparis_tarihi,
    st.sip_evrakno_seri,
    st.sip_evrakno_sira,
    st.kalem_sayisi,
    st.toplam_siparis_miktari,
    st.toplam_teslim_miktari,
    st.siparis_durumu

ORDER BY 
CASE
        WHEN MAX(mkt.mal_kabul_tarihi) IS NOT NULL 
        THEN DATEDIFF(day, st.siparis_tarihi, MAX(mkt.mal_kabul_tarihi))
        ELSE DATEDIFF(day, st.siparis_tarihi, GETDATE())
   END DESC ,
st.siparis_tarihi ASC,
    CASE WHEN COUNT(mkt.mal_kabul_tarihi) = 0 THEN 0 ELSE 1 END;