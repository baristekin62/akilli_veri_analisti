SELECT case when sth_giris_depo_no=101 then 'ATAEVLER'
WHEN sth_giris_depo_no=102 then 'Erikli'
when sth_giris_depo_no=103 then 'Kütahya'
when sth_giris_depo_no=104 then 'Ýhsaniye'
when sth_giris_depo_no=10 then 'Gülbahçe' else '' end  as [Depo],
  convert(varchar(max),sth_tarih,104) as [Tarih],
(sth_evrakno_seri +' - '+ CONVERT(varchar(max),sth_evrakno_sira)) as [Evrak No],
   CASE WHEN sth_fat_uid > '{00000000-0000-0000-0000-000000000000}' then 'Fatura' else 'irsaliye' end As[Evrak Durum],
  --cari_unvan1 'Cari Adý',
  sto_kod 'Stok Kod',
  sto_isim 'Stok Ýsmi',
  sum(sth_miktar) 'Miktar',
  ISNULL( (SELECT TOP 1 
        sas_satis_fiyat
        FROM dbo.SATINALMA_SARTLARI
        WITH (NOLOCK, INDEX = NDX_SATINALMA_SARTLARI_07)
        WHERE (sas_stok_kod=sto_kod AND (sas_depo_no=0 OR sas_depo_no is NULL)
        AND sas_basla_tarih<=convert(nvarchar(10),getdate(),112)
        AND (sas_bitis_tarih>=convert(nvarchar(10),getdate(),112) OR sas_bitis_tarih<='19101231'))
                  ORDER BY sas_evrtipi DESC, sas_depo_no DESC, sas_basla_tarih DESC, sas_create_date DESC, sas_bitis_tarih DESC
	    ),0) AS [Net Maliyet],
		( ISNULL( (SELECT TOP 1 
        sas_satis_fiyat
        FROM dbo.SATINALMA_SARTLARI
        WITH (NOLOCK, INDEX = NDX_SATINALMA_SARTLARI_07)
        WHERE (sas_stok_kod=sto_kod AND (sas_depo_no=0 OR sas_depo_no is NULL)
        AND sas_basla_tarih<=convert(nvarchar(10),getdate(),112)
        AND (sas_bitis_tarih>=convert(nvarchar(10),getdate(),112) OR sas_bitis_tarih<='19101231'))
                  ORDER BY sas_evrtipi DESC, sas_depo_no DESC, sas_basla_tarih DESC, sas_create_date DESC, sas_bitis_tarih DESC
	    ),0)*sum(sth_miktar) ) as [Toplam Tutar],
  sto_birim1_ad 'Birim'
FROM STOKLAR WITH(NOLOCK)
INNER JOIN STOK_HAREKETLERI
  ON sto_kod = sth_stok_kod

WHERE sto_isim like 'SRF.%%'
and sth_normal_iade=0 
and  sth_cins in (0,6)
and sth_tip in (0,2)
AND sth_evraktip in (17,3,13)
AND sth_tarih >= convert(date,'01.08.2024',104)
AND sth_tarih <= convert(date,'31.08.2024',104) 
GROUP BY sth_giris_depo_no,sth_tarih
, sth_fat_uid
,sto_kod
,sto_isim,
sto_birim1_ad,
sth_tarih,sth_evrakno_seri,sth_evrakno_sira
ORDER BY sth_giris_depo_no,sth_tarih asc
