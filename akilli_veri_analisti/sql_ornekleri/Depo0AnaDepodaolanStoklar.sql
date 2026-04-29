SELECT TOP (100) PERCENT
    ISNULL(ryn_ismi, '') as [Reyon],
    ISNULL(san_isim, '') as [Ana Grup],
    ISNULL(sta_isim, '') as [Alt Grup],
    sto_kod as [Stok Kodu],
    sto_isim as [Stok Adý],
    dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()) as [Stok Miktarý],
	dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()) as [Gülbahçe Stok Miktarý],
    dbo.fn_DepodakiMiktar(sto_kod, 5, GETDATE()) as [Samanlý Stok Miktarý],
    ISNULL(convert(varchar(max), (
        SELECT MAX(ssip_tarih)
        FROM DEPOLAR_ARASI_SIPARISLER
        WHERE sto_kod = ssip_stok_kod AND ssip_girdepo=@unit
    ), 104),'') as [SON SÝPARÝÞ TARÝHÝ],
	--ISNULL(convert(varchar(max), (
 --       SELECT ssip_evrakno_seri+'-'+convert(varchar(max),ssip_evrakno_sira,102)
 --       FROM DEPOLAR_ARASI_SIPARISLER
 --       WHERE sto_kod = ssip_stok_kod AND ssip_girdepo=@unit
 --   ), 104),'') as [EVRAK NO],
    ISNULL((SELECT TOP 1 ssip_miktar
     FROM DEPOLAR_ARASI_SIPARISLER
     WHERE sto_kod = ssip_stok_kod AND ssip_girdepo=@unit
     ORDER BY ssip_tarih DESC),'') as [SÝPARÝÞ MÝKTARI]
	 --   ISNULL((SELECT TOP 1 cari_unvan1
  --   FROM SIPARISLER
	 --LEFT JOIN CARI_HESAPLAR ON cari_kod=sip_musteri_kod
  --   WHERE sto_kod = sip_stok_kod AND sip_depono=@unit
  --   ORDER BY sip_tarih DESC),'') as [SÝPARÝÞ CARÝ]
FROM STOKLAR WITH (NOLOCK)
LEFT JOIN STOK_REYONLARI ON ryn_kod = sto_reyon_kodu
LEFT JOIN STOK_ANA_GRUPLARI ON san_kod = sto_anagrup_kod
LEFT JOIN STOK_ALT_GRUPLARI ON sta_kod = sto_altgrup_kod
LEFT JOIN STOK_DEPO_DETAYLARI ON sto_kod = sdp_depo_kod
WHERE dbo.fn_DepodakiMiktar(sto_kod, @unit, GETDATE()) = 0
AND dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE())>0 or dbo.fn_DepodakiMiktar(sto_kod, 5, GETDATE())>0
  AND ryn_ismi NOT LIKE 'ODUL KART'
  AND ryn_ismi NOT LIKE 'STOK YOK'
  AND ryn_ismi NOT LIKE 'TICARI SARF'
  AND sdp_sipdursun = 0
  AND sdp_satisdursun = 0
  AND sdp_depo_no = @unit
  AND sdp_yerkodu ='DEPO'
  
GROUP BY ryn_ismi, san_isim, sta_isim, sto_kod, sto_isim
ORDER BY 1, 2, 3, 5