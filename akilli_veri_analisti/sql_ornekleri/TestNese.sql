SELECT TOP (100) PERCENT
    ISNULL(ryn_ismi, '') as [Reyon],
    ISNULL(san_isim, '') as [Ana Grup],
    ISNULL(sta_isim, '') as [Alt Grup],
    sto_kod as [Stok Kodu],
    sto_isim as [Stok Adý],
	ISNULL((SELECT TOP 1 cari_unvan1
     FROM STOKLAR
     LEFT JOIN CARI_HESAPLAR ON cari_kod=sto_sat_cari_kod
     WHERE  sip_depono=@unit
     ORDER BY sip_tarih DESC),'') as [STOK CARÝ ADI],
    dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()) as [Stok Miktarý],
    ISNULL(convert(varchar(max), (
        SELECT MAX(sip_tarih)
        FROM SIPARISLER
        WHERE sto_kod = sip_stok_kod AND sip_depono=@unit
    ), 104),'') as [SON SÝPARÝÞ TARÝHÝ],
    ISNULL((SELECT TOP 1 sip_miktar
     FROM SIPARISLER
     WHERE sto_kod = sip_stok_kod AND sip_depono=@unit
     ORDER BY sip_tarih DESC),'') as [SÝPARÝÞ MÝKTARI],
    ISNULL((SELECT TOP 1 cari_unvan1
     FROM SIPARISLER
     LEFT JOIN CARI_HESAPLAR ON cari_kod=sip_musteri_kod
     WHERE sto_kod = sip_stok_kod AND sip_depono=@unit
     ORDER BY sip_tarih DESC),'') as [SÝPARÝÞ CARÝ],
    DATEDIFF(day, 
        ISNULL(
            (SELECT MAX(sth_tarih) 
             FROM STOK_HAREKETLERI 
             WHERE sth_stok_kod = sto_kod 
               AND (@unit = sth_giris_depo_no OR @unit = sth_cikis_depo_no)
               AND (
                   -- Giriþ hareketi ise ve çýkýþ deposu boþsa (stok artýþý)
                   (@unit = sth_giris_depo_no AND sth_cikis_depo_no IS NULL)
                   OR
                   -- Çýkýþ hareketi ise (stok azalýþý)
                   (@unit = sth_cikis_depo_no)
               )
               AND sth_tarih <= GETDATE()
               AND NOT EXISTS (
                   SELECT 1 
                   FROM STOK_HAREKETLERI sth2 
                   WHERE sth2.sth_stok_kod = sto_kod 
                     AND sth2.sth_tarih > sth_tarih 
                     AND (@unit = sth2.sth_giris_depo_no OR @unit = sth2.sth_cikis_depo_no)
               )
            ),
            (SELECT MIN(sth_tarih) FROM STOK_HAREKETLERI WHERE sth_stok_kod = sto_kod AND (@unit = sth_giris_depo_no OR @unit = sth_cikis_depo_no))
        ), 
        GETDATE()) as [Sýfýr Stokta Geçen Gün Sayýsý]
FROM STOKLAR WITH (NOLOCK)
LEFT JOIN STOK_REYONLARI ON ryn_kod = sto_reyon_kodu
LEFT JOIN STOK_ANA_GRUPLARI ON san_kod = sto_anagrup_kod
LEFT JOIN STOK_ALT_GRUPLARI ON sta_kod = sto_altgrup_kod
LEFT JOIN STOK_DEPO_DETAYLARI ON sto_kod = sdp_depo_kod
WHERE dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()) = 0
  AND ryn_ismi NOT LIKE 'ODUL KART'
  AND ryn_ismi NOT LIKE 'STOK YOK'
  AND ryn_ismi NOT LIKE 'TICARI SARF'
  AND sdp_sipdursun = 0 and sdp_Pasif_fl=0
  AND sdp_depo_no = @unit
GROUP BY ryn_ismi, san_isim, sta_isim, sto_kod, sto_isim
ORDER BY 1, 2, 3, 5