--STOK DETAY LÝSTESÝ -- BARIÞ TEKÝN © --

SELECT TOP (100) PERCENT
    sto_kod AS [STOK KODU],
    (SELECT TOP (1)
        bar_kodu
     FROM dbo.BARKOD_TANIMLARI AS BARKOD_TANIMLARI
     WHERE (bar_stokkodu = dbo.STOKLAR.sto_kod))
     AS BARKODU,
    sto_isim AS [STOK ISMI],
    sto_birim1_ad AS [BÝRÝM],
    sta_isim AS [ALT GRUP],
    dbo.fn_StokSatisFiyati(sto_kod, 1, 0, 1) AS [Satýþ Fiyatý],
    (SELECT TOP (1)
        CASE
            WHEN sth_miktar <> 0 AND sth_miktar IS NOT NULL THEN dbo.fn_StokHareketVergiDahilNetDeger(
                sth_tutar, sth_iskonto1, sth_iskonto2, sth_iskonto3, sth_iskonto4, sth_iskonto5, sth_iskonto6,
                sth_masraf1, sth_masraf2, sth_masraf3, sth_masraf4, sth_otvtutari, sth_oivtutari, sth_tip, 0,
                sth_har_doviz_kuru, sth_alt_doviz_kuru, sth_stok_doviz_kuru, sth_vergi, 0, 0, 0, 0) / sth_miktar 
            ELSE 0
        END AS Expr1
    FROM dbo.STOK_HAREKETLERI WITH (NOLOCK)
    WHERE (sth_tip = 0)
    AND (NOT (sth_cins IN (15, 9, 6)))
    AND (sth_evraktip IN (13, 3))
    AND (sth_stok_kod = dbo.STOKLAR.sto_kod)
    AND (sth_normal_iade = 0))
    AS [SON GIRIS FIYATI],

    dbo.fn_DepodakiMiktar(sto_kod, 10, DATEADD(DAY, -DATEDIFF(DAY, @P1, @P0), @P0)) AS [GÜLBAHÇE @P1 GÜN ÖNCEKÝ DEPO MIKTAR],
    dbo.fn_DepodakiMiktar(sto_kod, 10, @P0) AS [GÜLBAHÇE DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 101, DATEADD(DAY, -DATEDIFF(DAY, @P1, @P0), @P0)) AS [ATAEVLER @P1 GÜN ÖNCEKÝ DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 101, @P0) AS [ATAEVLER DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 102, DATEADD(DAY, -DATEDIFF(DAY, @P1, @P0), @P0)) AS [ERÝKLÝ @P1 GÜN ÖNCEKÝ DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 102, @P0) AS [ERÝKLÝ DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 103, DATEADD(DAY, -DATEDIFF(DAY, @P1, @P0), @P0)) AS [KÜTAHYA @P1 GÜN ÖNCEKÝ DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 103, @P0) AS [KÜTAHYA DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 104, DATEADD(DAY, -DATEDIFF(DAY, @P1, @P0), @P0)) AS [ÝHSANÝYE @P1 GÜN ÖNCEKÝ DEPO MIKTAR],
     dbo.fn_DepodakiMiktar(sto_kod, 104, @P0) AS [ÝHSANÝYE DEPO MIKTAR]
FROM dbo.STOKLAR WITH (NOLOCK)
JOIN STOK_ALT_GRUPLARI ON sta_kod = sto_altgrup_kod
ORDER BY [STOK KODU]
