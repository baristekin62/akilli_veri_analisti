SELECT
	dbo.fn_ReyonIsmi(sto_reyon_kodu) as Kategori_1,
	dbo.fn_AnaGrupIsmi(sto_anagrup_kod) as Kategori_2,
    sth_stok_kod AS Stok_Kodu, 
    sto_isim AS Stok_Adi, 
	sto_birim1_ad as Birim,
	ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonAlisTarihi(sth_stok_kod, @unit), 104), '') AS [SON ALIÞ TARÝHÝ],
	 ISNULL(CONVERT(VARCHAR(MAX), dbo.fn_AHZ_SonSatisTarihi(sth_stok_kod, @unit), 104), '') AS [SON SATIÞ TARÝHÝ],
	 dbo.fn_DepodakiMiktar(sth_stok_kod,@unit,getdate()) as [DEPO MÝKTARI],
    SUM(sth_miktar) AS Toplam_Satis_Miktari, 
    SUM(sth_miktar * sth_tutar) AS Toplam_Ciro
FROM STOK_HAREKETLERI
JOIN STOKLAR ON sth_stok_kod = sto_kod
WHERE sth_tarih BETWEEN @P0 AND @P1
AND sth_cikis_depo_no=@unit
AND sth_tip = 1  
AND sth_cins = 1 
AND sth_evraktip in (1,4)
AND sto_isim not like 'Taným%%' and  sto_isim not like 'srf%%' and sto_isim not like 'IPTAL%%'
GROUP BY sth_stok_kod, sto_isim,sto_reyon_kodu,sto_anagrup_kod,sto_birim1_ad
ORDER BY Toplam_Satis_Miktari ASC
OFFSET 0 ROWS FETCH NEXT 1000 ROWS ONLY;
