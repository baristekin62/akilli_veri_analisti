SELECT
dbo.fn_ReyonIsmi(sto_reyon_kodu) as [Kategori 1],
dbo.fn_AnaGrupIsmi(sto_anagrup_kod) as [Kategori 2],
dbo.fn_AltGrupIsmi(sto_anagrup_kod,sto_altgrup_kod) as [Kategori 3],
dbo.fn_SektorIsmi(sto_sektor_kodu) as [Kategori 4],
  convert(varchar(max),sth_tarih,104) as [Tarih],
(sth_evrakno_seri +' - '+ CONVERT(varchar(max),sth_evrakno_sira)) as [Evrak No],
max(sth_belge_no) as [Belge No],
   CASE WHEN sth_fat_uid > '{00000000-0000-0000-0000-000000000000}' then 'Fatura' else 'irsaliye' end As[Evrak Durum],
  sto_kod 'Stok Kod',
  sto_isim 'Stok Ýsmi',
  sum(sth_miktar) 'Miktar',
  sto_birim1_ad 'Birim',
  cari_unvan1 'Cari Adý',
 dbo.fn_KullaniciUzunAdi(sth_create_user) AS [KAYIT EDEN]
FROM STOKLAR WITH(NOLOCK)
INNER JOIN STOK_HAREKETLERI
  ON sto_kod = sth_stok_kod
INNER JOIN CARI_HESAPLAR
  ON cari_kod = sth_cari_kodu
WHERE sth_giris_depo_no=@unit
and sth_normal_iade=0 
and sth_cins=0
and sth_tip=0
AND sth_evraktip in (3,13)
AND sth_tarih >= @P0
AND sth_tarih <= @P1
GROUP BY sth_tarih,
sto_reyon_kodu,
sto_anagrup_kod,
sto_altgrup_kod,
sto_sektor_kodu,
sth_belge_no,
sth_fat_uid,
cari_unvan1,
sto_birim1_ad,
sth_tarih,sth_evrakno_seri,sth_evrakno_sira,sth_create_user,sto_kod,sto_isim
ORDER BY sth_tarih desc,cari_unvan1
