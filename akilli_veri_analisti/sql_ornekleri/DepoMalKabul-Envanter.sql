SELECT
  convert(varchar(max),sth_tarih,104) as [Tarih],
(sth_evrakno_seri +' - '+ CONVERT(varchar(max),sth_evrakno_sira)) as [Evrak No],
max(sth_belge_no) as [Belge No],
   CASE WHEN sth_fat_uid > '{00000000-0000-0000-0000-000000000000}' then 'Fatura' else 'irsaliye' end As[Evrak Durum],
  sto_kod 'Stok Kod',
  sto_isim 'Stok İsmi',
  sum(sth_miktar) 'Miktar',
  sto_birim1_ad 'Birim',
  ISNULL
  ((SELECT
    netf
  FROM dbo.fn_satsartbak1(sto_kod, sth_tarih, 0)), 0) AS [SAŞ],
  ( ISNULL
  ((SELECT
    netf
  FROM dbo.fn_satsartbak1(sto_kod, sth_tarih, 0)), 0) *sum(sth_miktar)) as Envanter,
  cari_unvan1 'Cari Adı',
 dbo.fn_KullaniciUzunAdi(sth_create_user) AS [KAYIT EDEN]
FROM STOKLAR WITH(NOLOCK)
INNER JOIN STOK_HAREKETLERI
  ON sto_kod = sth_stok_kod
INNER JOIN CARI_HESAPLAR
  ON cari_kod = sth_cari_kodu
WHERE sth_giris_depo_no=10 OR sth_giris_depo_no=5
and sth_normal_iade=0 
and sth_cins=0
and sth_tip=0
AND sth_evraktip in (3,13)
AND sth_tarih >= '20260401'
AND sth_tarih <= '20260430'
GROUP BY sth_tarih,
sth_belge_no,
sth_fat_uid,
cari_unvan1,
sto_birim1_ad,
sth_tarih,sth_evrakno_seri,sth_evrakno_sira,sth_create_user,sto_kod,sto_isim
ORDER BY sth_tarih desc,cari_unvan1