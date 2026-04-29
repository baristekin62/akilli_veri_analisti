--STOK DETAY LÝSTESÝ -- BARIÞ TEKÝN © --

SELECT TOP (100) PERCENT
    sto_kod AS [STOK KODU],
  (SELECT TOP (1)
    bar_kodu
  FROM dbo.BARKOD_TANIMLARI AS BARKOD_TANIMLARI
  WHERE (bar_stokkodu = dbo.STOKLAR.sto_kod))
  AS BARKODU,
  sto_isim AS [STOK ISMI],
  sto_birim1_ad as [BÝRÝM],
  sta_isim as [ALT GRUP],
  dbo.fn_StokSatisFiyati(sto_kod, 1, 0, 1) AS msg_S_0006,
--  dbo.fn_StokSatisFiyati(sto_kod, 1, 1, 1) AS MRK,
--  dbo.fn_StokSatisFiyati(sto_kod, 1, 120001, 1) AS [GÜLBAHÇE ANA DEPO],
-- dbo.fn_StokSatisFiyati(sto_kod, 1, 121001, 1) AS [ATAEVLER ANA DEPO],
-- dbo.fn_StokSatisFiyati(sto_kod, 1, 121002, 1) AS [ERÝKLÝ ANA DEPO],
 -- dbo.fn_StokSatisFiyati(sto_kod, 1, 121003, 1) AS [KÜTAHYA ANA DEPO],
 -- dbo.fn_StokSatisFiyati(sto_kod, 1, 121004, 1) AS [ÝHSANÝYE ANA DEPO],
 -- dbo.fn_DovizIsmi(dbo.fn_StokFiyatDovizCinsi(sto_kod, 1, 0, 1))
 --AS msg_S_1173,
 -- dbo.fn_EldekiMiktar(sto_kod) AS msg_S_0165,
  (SELECT TOP (1)
    CASE
      WHEN sth_miktar <> 0 AND
        sth_miktar IS NOT NULL THEN dbo.fn_StokHareketVergiDahilNetDeger(sth_tutar, sth_iskonto1, sth_iskonto2,
        sth_iskonto3, sth_iskonto4, sth_iskonto5, sth_iskonto6, sth_masraf1, sth_masraf2, sth_masraf3, sth_masraf4, sth_otvtutari, sth_oivtutari, sth_tip, 0,
        sth_har_doviz_kuru, sth_alt_doviz_kuru, sth_stok_doviz_kuru, sth_vergi, 0, 0, 0, 0) / sth_miktar 
      ELSE 0
    END AS Expr1
  FROM dbo.STOK_HAREKETLERI WITH (NOLOCK)
  WHERE (sth_tip = 0)
  AND (NOT (sth_cins IN (15, 9, 6)))
  AND (sth_evraktip IN (13, 3))
  AND (sth_stok_kod = dbo.STOKLAR.sto_kod)
  AND (sth_normal_iade = 0) )
  --ORDER BY sth_Guid DESC, sth_tarih DESC)
  AS [SON GIRIS FIYATI],
  --dbo.fn_VergiYuzde(sto_perakende_vergi) AS [PER.VERGI],
  --dbo.fn_VergiYuzde(sto_toptan_vergi) AS [TOP.VERGI],
  --dbo.fn_DepodakiMiktar(sto_kod, 10, DATEADD(DAY, @P2*-1, @P0)) AS [GÜLBAHÇE @P2 GÜN ÖNCEKÝ DEPO MIKTAR],
--dbo.fn_DepodakiMiktar(sto_kod, 1, GETDATE()) AS [Merkez Depo],
dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()) AS [Gülbahçe Ana Depo],
dbo.fn_DepodakiMiktar(sto_kod, 11, GETDATE()) AS [Gülbahçe Ýade Depo],
dbo.fn_DepodakiMiktar(sto_kod, 101, GETDATE()) AS [Ataevler Depo],
dbo.fn_DepodakiMiktar(sto_kod, 501, GETDATE()) AS [Ataevler Ýade Depo],
dbo.fn_DepodakiMiktar(sto_kod, 102, GETDATE()) AS [Erikli Depo],
dbo.fn_DepodakiMiktar(sto_kod, 502, GETDATE()) AS [Erikli Ýade Depo],
dbo.fn_DepodakiMiktar(sto_kod, 103, GETDATE()) AS [Kütahya Depo],
dbo.fn_DepodakiMiktar(sto_kod, 503, GETDATE()) AS [Kütahya Ýade Depo],
dbo.fn_DepodakiMiktar(sto_kod, 104, GETDATE()) AS [Ýhsaniye Depo],
dbo.fn_DepodakiMiktar(sto_kod, 504, GETDATE()) AS [Ýhsaniye Ýade Depo],
dbo.fn_DepodakiMiktar(sto_kod, 105, GETDATE()) AS [Ýnegöl Depo],
dbo.fn_DepodakiMiktar(sto_kod, 505, GETDATE()) AS [Ýnegöl Ýade Depo],
dbo.fn_DepodakiMiktar(sto_kod, 900, GETDATE()) AS [Gülbahçe Satýþ Depo],

dbo.fn_DepodakiMiktar(sto_kod, 10, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 11, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 101, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 102, GETDATE()) +  
dbo.fn_DepodakiMiktar(sto_kod, 103, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 104, GETDATE()) +
dbo.fn_DepodakiMiktar(sto_kod, 105, GETDATE()) +
dbo.fn_DepodakiMiktar(sto_kod, 505, GETDATE()) +
dbo.fn_DepodakiMiktar(sto_kod, 900, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 501, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 502, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 503, GETDATE()) + 
dbo.fn_DepodakiMiktar(sto_kod, 504, GETDATE())
AS [Toplam MÝKTAR], 

  ISNULL
  ((SELECT
    netf
  FROM dbo.fn_satsartbak1(dbo.STOKLAR.sto_kod, @P0, 0)), 0) AS [SAÞ]
  --ISNULL
  --((SELECT
  --  netf
  --FROM dbo.fn_satsartbak2(dbo.STOKLAR.sto_kod, @P0, 0)), 0) AS [PRO SAS],
  --ISNULL
  --((SELECT
  --  sas_net_alis_kdvli
  --FROM dbo.fn_satsartbak1(dbo.STOKLAR.sto_kod, @P0, 2)), 0) AS [DEPO KDVLI SAS],
  --ISNULL
  --((SELECT
   -- sas_net_alis_kdvli
  --FROM dbo.fn_satsartbak2(dbo.STOKLAR.sto_kod, @P0, 2)), 0) AS [DEPO PRO SAS]
FROM dbo.STOKLAR WITH (NOLOCK)
JOIN STOK_ALT_GRUPLARI ON sta_kod=sto_altgrup_kod
ORDER BY sto_isim