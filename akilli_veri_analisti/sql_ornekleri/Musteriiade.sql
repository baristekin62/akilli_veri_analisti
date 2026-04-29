SELECT convert(varchar(max),sth_tarih,104) as [TARÝH],
sth_stok_kod AS [STOK KOD],
dbo.fn_StokIsmi(sth_stok_kod) AS [STOK ADI],
ISNULL((SELECT cari_unvan1 from CARI_HESAPLAR where cari_kod=sth_cari_kodu),'Nihai Tüketici') as [CARÝ ADI],
sum(sth_miktar) as [ÝADE MÝKTARI]
,round(sum(sth_miktar)*sum(sth_tutar+sth_vergi),2) AS [ÝADE TUTARI] FROM STOK_HAREKETLERI WITH(NOLOCK)
WHERE sth_tip=0 and
sth_cins=1 and
sth_normal_iade IN (1) and
sth_evraktip IN (3,13) and
sth_tarih>=@P0 and sth_tarih<=@P1 and sth_giris_depo_no=@unit

GROUP BY sth_tarih,sth_stok_kod,sth_miktar,sth_tutar,sth_vergi,sth_cari_kodu
