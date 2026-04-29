SELECT  S.sto_kod as [Stok Kod]  ,S.sto_isim as [Ürün Adý]   ,S.sto_birim1_ad as [Ana Birim]  ,S.sto_birim2_ad as [Ýkinci Birim] ,ABS(S.sto_birim2_katsayi) as [Koli Ýçi]     ,SUM(pro_miktar) as [Sipariþ Miktarý] 
FROM [MikroDB_V16_OZEN_GROSS].[dbo].[PROFORMA_SIPARISLER] AS PS WITH (NOLOCK) 
INNER JOIN STOKLAR AS S WITH (NOLOCK) on PS.pro_stokkodu = S.sto_kod
where PS.pro_create_date between Convert(datetime, @P0, 120) and Convert(datetime, @P1, 120) and PS.pro_depono = @unit and PS.pro_special2 = 2
GROUP BY S.sto_kod, S.sto_isim,S.sto_birim1_ad,S.sto_birim2_ad,sto_birim2_katsayi