SELECT 
    SR.ryn_ismi AS [Reyon Adý],
    SA.san_isim AS [Ana Grup Adý],
    sta.sta_isim AS [Alt Grup Adý],
    s.sto_kod AS [Stok Kod],
    s.sto_isim AS [Stok Adý],
    (dbo.fn_DepodakiMiktar(s.sto_kod, 10, GETDATE())) AS 'Gülbahçe Stok',
	--(dbo.fn_DepodakiMiktar(s.sto_kod, 5, GETDATE())) AS 'Samanlý Stok',

        MAX(CASE WHEN sd.sdp_depo_no = 5 THEN sd.sdp_yerkodu ELSE '' END) AS [SAMANLI],
    MAX(CASE WHEN sd.sdp_depo_no = 5 THEN 
        CASE WHEN sd.sdp_sipdursun = 0 THEN 'Sipariþe Açýk' ELSE 'Sipariþe Kapalý' END 
        ELSE '' END) AS [SAMANLI  Sipariþ Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 5 THEN 
        CASE WHEN sd.sdp_malkabuldursun = 0 THEN 'Mal Kabule Açýk' ELSE 'Mal Kabule Kapalý' END 
        ELSE '' END) AS [SAMANLI  Mal Kabul Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 5 THEN 
        CASE WHEN sd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END 
        ELSE '' END) AS [SAMANLI Aktif/Pasif],
    (dbo.fn_DepodakiMiktar(s.sto_kod, 5, GETDATE())) AS ' Samanlý Stok',

    MAX(CASE WHEN sd.sdp_depo_no = 101 THEN sd.sdp_yerkodu ELSE '' END) AS [ATAEVLER],
    MAX(CASE WHEN sd.sdp_depo_no = 101 THEN 
        CASE WHEN sd.sdp_sipdursun = 0 THEN 'Sipariþe Açýk' ELSE 'Sipariþe Kapalý' END 
        ELSE '' END) AS [Ataevler Sipariþ Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 101 THEN 
        CASE WHEN sd.sdp_malkabuldursun = 0 THEN 'Mal Kabule Açýk' ELSE 'Mal Kabule Kapalý' END 
        ELSE '' END) AS [ATAEVLER Mal Kabul Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 101 THEN 
        CASE WHEN sd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END 
        ELSE '' END) AS [ATAEVLER Aktif/Pasif],
    (dbo.fn_DepodakiMiktar(s.sto_kod, 101, GETDATE())) AS 'Ataevler Stok',

    MAX(CASE WHEN sd.sdp_depo_no = 102 THEN sd.sdp_yerkodu ELSE '' END) AS [ERÝKLÝ],
    MAX(CASE WHEN sd.sdp_depo_no = 102 THEN 
        CASE WHEN sd.sdp_sipdursun = 0 THEN 'Sipariþe Açýk' ELSE 'Sipariþe Kapalý' END 
        ELSE '' END) AS [Erikli Sipariþ Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 102 THEN 
        CASE WHEN sd.sdp_malkabuldursun = 0 THEN 'Mal Kabule Açýk' ELSE 'Mal Kabule Kapalý' END 
        ELSE '' END) AS [ERÝKLÝ Mal Kabul Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 102 THEN 
        CASE WHEN sd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END 
        ELSE '' END) AS [ERÝKLÝ Aktif/Pasif],
    (dbo.fn_DepodakiMiktar(s.sto_kod, 102, GETDATE())) AS 'Erikli Stok',

    MAX(CASE WHEN sd.sdp_depo_no = 103 THEN sd.sdp_yerkodu ELSE '' END) AS [KÜTAHYA],
    MAX(CASE WHEN sd.sdp_depo_no = 103 THEN 
        CASE WHEN sd.sdp_sipdursun = 0 THEN 'Sipariþe Açýk' ELSE 'Sipariþe Kapalý' END 
        ELSE '' END) AS [Kütahya Sipariþ Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 103 THEN 
        CASE WHEN sd.sdp_malkabuldursun = 0 THEN 'Mal Kabule Açýk' ELSE 'Mal Kabule Kapalý' END 
        ELSE '' END) AS [KÜTAHYA Mal Kabul Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 103 THEN 
        CASE WHEN sd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END 
        ELSE '' END) AS [KÜTAHYA Aktif/Pasif],
    (dbo.fn_DepodakiMiktar(s.sto_kod, 103, GETDATE())) AS 'Kütahya Stok',

    MAX(CASE WHEN sd.sdp_depo_no = 104 THEN sd.sdp_yerkodu ELSE '' END) AS [ÝHSANÝYE],
    MAX(CASE WHEN sd.sdp_depo_no = 104 THEN 
        CASE WHEN sd.sdp_sipdursun = 0 THEN 'Sipariþe Açýk' ELSE 'Sipariþe Kapalý' END 
        ELSE '' END) AS [Ýhsaniye Sipariþ Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 104 THEN 
        CASE WHEN sd.sdp_malkabuldursun = 0 THEN 'Mal Kabule Açýk' ELSE 'Mal Kabule Kapalý' END 
        ELSE '' END) AS [ÝHSANÝYE Mal Kabul Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 104 THEN 
        CASE WHEN sd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END 
        ELSE '' END) AS [ÝHSANÝYE Aktif/Pasif],
    (dbo.fn_DepodakiMiktar(s.sto_kod, 104, GETDATE())) AS 'Ýhsaniye Stok',
	
	   MAX(CASE WHEN sd.sdp_depo_no = 105 THEN sd.sdp_yerkodu ELSE '' END) AS [ÝHSANÝYE],
    MAX(CASE WHEN sd.sdp_depo_no = 105 THEN 
        CASE WHEN sd.sdp_sipdursun = 0 THEN 'Sipariþe Açýk' ELSE 'Sipariþe Kapalý' END 
        ELSE '' END) AS [Ýnegöl Sipariþ Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 105 THEN 
        CASE WHEN sd.sdp_malkabuldursun = 0 THEN 'Mal Kabule Açýk' ELSE 'Mal Kabule Kapalý' END 
        ELSE '' END) AS [Ýnegöl Mal Kabul Durumu],
    MAX(CASE WHEN sd.sdp_depo_no = 105 THEN 
        CASE WHEN sd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END 
        ELSE '' END) AS [Ýnegöl Aktif/Pasif],
    (dbo.fn_DepodakiMiktar(s.sto_kod, 105, GETDATE())) AS 'Ýnegöl Stok',

    MAX(CASE WHEN sd.sdp_Pasif_fl = 0 THEN 'Aktif' ELSE 'Pasif' END) AS [Aktif/Pasif],
    MAX(ch.cari_kod) AS [Cari Kod],
    MAX(ch.cari_unvan1) AS [Cari Adý]
FROM STOKLAR s WITH (NOLOCK)
LEFT OUTER JOIN STOK_DEPO_DETAYLARI sd WITH (NOLOCK) ON s.sto_kod = sd.sdp_depo_kod
LEFT JOIN STOK_REYONLARI SR WITH (NOLOCK) ON s.sto_reyon_kodu = SR.ryn_kod
LEFT JOIN STOK_ANA_GRUPLARI SA WITH (NOLOCK) ON s.sto_anagrup_kod = SA.san_kod
LEFT JOIN STOK_ALT_GRUPLARI STA WITH (NOLOCK) ON s.sto_altgrup_kod = sta.sta_kod
LEFT JOIN CARI_HESAPLAR CH WITH (NOLOCK) ON sd.sdp_sat_cari_kod = CH.cari_kod
WHERE 
    sto_isim NOT LIKE 'TCR.%' 
    AND sto_isim NOT LIKE 'KDV%' 
    AND sto_isim NOT LIKE 'KIRTASIYE' 
    AND sto_isim NOT LIKE 'TEK.DIS%' 
    AND sto_isim NOT LIKE 'TEK DIS%' 
    AND sto_isim NOT LIKE 'IPTAL%' 
    AND sto_isim NOT LIKE 'TANIMSIZ%' 
    AND sto_isim NOT LIKE 'XXXX%'    
    AND san_isim NOT LIKE 'HEDIYE KART'
    AND san_isim NOT LIKE 'TICARI SARF'
GROUP BY 
    SR.ryn_ismi, 
    SA.san_isim, 
    sta.sta_isim, 
    s.sto_kod, 
    s.sto_isim
ORDER BY 
    SA.san_isim, 
    sta.sta_isim, 
    s.sto_kod, 
    s.sto_isim;
