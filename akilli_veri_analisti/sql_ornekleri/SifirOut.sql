SELECT TOP (100) PERCENT
    ISNULL(CASE WHEN san_isim='MANAV' then 'MANAV' ELSE ryn_ismi END, '') as [Reyon],
    ISNULL(san_isim, '') as [Ana Grup],
    ISNULL(sta_isim, '') as [Alt Grup],
	sdp_yerkodu as [Tedarik türü],
	 dbo.fn_DepodakiMiktar(sto_kod,10,GETDATE()) as 'Ana Depo Miktarý',
    sto_kod as [Stok Kodu],
    sto_isim as [Stok Adý],
    dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()) as [Stok Miktarý],
	ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonAlisTarihi(sto_kod, @unit), 104), '') AS [SON ALIÞ TARÝHÝ],
ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonSatisTarihi(sto_kod, @unit), 104), '') AS [SON SATIÞ TARÝHÝ],	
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
	 dbo.fn_30GunlukSatýs(sto_kod, @unit, GETDATE()-1) as [ Son 30 Günlük Satýþ],
    DATEDIFF(day, 
        ISNULL(
            (SELECT MAX(sth_tarih) 
             FROM STOK_HAREKETLERI 
             WHERE sth_stok_kod = sto_kod 
               AND (@unit = sth_giris_depo_no OR @unit = sth_cikis_depo_no) AND sth_cins <>9
               AND (

                   (@unit = sth_giris_depo_no AND sth_cikis_depo_no IS NULL)
                   OR

                   (@unit = sth_cikis_depo_no)
               )
               AND sth_tarih <= GETDATE()
               AND NOT EXISTS (
                   SELECT 1 
                   FROM STOK_HAREKETLERI sth2 
                   WHERE sth2.sth_stok_kod = sto_kod 
                     AND sth2.sth_tarih > sth_tarih 
                     AND (@unit = sth2.sth_giris_depo_no OR @unit = sth2.sth_cikis_depo_no) AND sth2.sth_cins <>9
               )
            ),
            (SELECT MIN(sth_tarih) FROM STOK_HAREKETLERI WHERE sth_stok_kod = sto_kod  AND (@unit = sth_giris_depo_no OR @unit = sth_cikis_depo_no))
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
GROUP BY ryn_ismi, san_isim, sta_isim, sto_kod, sto_isim,sdp_yerkodu
ORDER BY 1, 2, 3, 5