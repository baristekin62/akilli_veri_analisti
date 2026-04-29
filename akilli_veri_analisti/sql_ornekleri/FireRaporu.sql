SELECT
dbo.fn_DepoIsmi(sth_cikis_depo_no) as [DEPO],
convert(varchar(max),sth_tarih,104) as [TARÝH],
sth_evrakno_seri+ ' - '+ convert(varchar(max),sth_evrakno_sira,104) as [EVRAK NO]
,ryn_ismi as [REYON]
,san_isim as [ANA GRUP]
,sta_isim as [ALT GRUP],

  sto_kod AS [STOK KOD],
  sto_isim AS [STOK ADI],
  SUM(sth_miktar) AS [FÝRE MÝKTARI],
  dbo.fn_StokSatisFiyati(sto_kod, 1,1, 0) AS [SATIÞ FÝYAT], 
dbo.fn_KullaniciUzunAdi(sth_create_user) AS [KAYIT EDEN]

FROM STOKLAR WITH(NOLOCK)
INNER JOIN STOK_HAREKETLERI ON sto_kod = sth_stok_kod
INNER JOIN STOK_REYONLARI ON sto_reyon_kodu = ryn_kod
INNER JOIN STOK_ANA_GRUPLARI ON sto_anagrup_kod = san_kod
INNER JOIN STOK_ALT_GRUPLARI ON sto_altgrup_kod = sta_kod
--INNER JOIN DEPOLAR ON sth_cikis_depo_no = dep_no
WHERE  sth_tip = 1
  AND sth_cins = 4
  AND sth_normal_iade = 0
  AND sth_evraktip = 0
  --AND san_kod = '200.30'
  AND sth_tarih >= @P0 and sth_tarih <= @P1
GROUP BY sth_tarih,san_isim,sto_kod, sto_isim,sth_create_user,sth_evrakno_seri,sth_evrakno_sira,ryn_ismi,sta_isim,sth_cikis_depo_no
ORDER BY sth_tarih desc,sto_kod; 