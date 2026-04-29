SELECT 
         dbo.fn_ReyonIsmi(sto_reyon_kodu) AS [Reyon Adý],
        sto_kod AS [Stok Kodu],
        sto_isim AS [Stok Adý],
        CONVERT(VARCHAR(MAX), sto_create_date, 104) AS [Açýlýþ Tarihi],
        ROUND(dbo.fn_StokSatisFiyati(sto_kod, 1, '', ''), 2) AS [Satýþ Fiyatý],
        ROUND(ISNULL((
            SELECT TOP 1 
                sas_net_alis_kdvli
            FROM dbo.SATINALMA_SARTLARI WITH (NOLOCK, INDEX = NDX_SATINALMA_SARTLARI_07)
            WHERE sas_stok_kod = sto_kod 
                AND (sas_depo_no = 0 OR sas_depo_no IS NULL)
                AND sas_basla_tarih <= CONVERT(NVARCHAR(10), GETDATE(), 112)
                AND (sas_bitis_tarih >= CONVERT(NVARCHAR(10), GETDATE(), 112) OR sas_bitis_tarih <= '19101231')
            ORDER BY sas_evrtipi DESC, sas_depo_no DESC, sas_basla_tarih DESC, sas_create_date DESC, sas_bitis_tarih DESC
        ), 0), 2) AS [Satýnalma Þartý],
        CASE 
            WHEN ROUND(dbo.fn_StokSatisFiyati(sto_kod, 1, '', ''), 2) > 0 THEN 
                ROUND(((ROUND(dbo.fn_StokSatisFiyati(sto_kod, 1, '', ''), 2) - ROUND(ISNULL((
                    SELECT TOP 1 
                        sas_net_alis_kdvli
                    FROM dbo.SATINALMA_SARTLARI WITH (NOLOCK, INDEX = NDX_SATINALMA_SARTLARI_07)
                    WHERE sas_stok_kod = sto_kod 
                        AND (sas_depo_no = 0 OR sas_depo_no IS NULL)
                        AND sas_basla_tarih <= CONVERT(NVARCHAR(10), GETDATE(), 112)
                        AND (sas_bitis_tarih >= CONVERT(NVARCHAR(10), GETDATE(), 112) OR sas_bitis_tarih <= '19101231')
                    ORDER BY sas_evrtipi DESC, sas_depo_no DESC, sas_basla_tarih DESC, sas_create_date DESC, sas_bitis_tarih DESC
                ), 0), 2)) / ROUND(dbo.fn_StokSatisFiyati(sto_kod, 1, '', ''), 2) * 100), 2)
            ELSE 0 
        END AS [Kar Marjý],
		--// ALIÞ-SATIÞ MÝKTARI//
		 dbo.bt_AlisMiktar(sto_kod,101,sto_create_date,CAST(GETDATE() AS DATE)) AS [ATAEVLER ALIÞ MIK.],
		 dbo.bt_SatisMiktar(sto_kod,101,sto_create_date,CAST(GETDATE() AS DATE)) AS [ATAEVLER SATIS MIK.],
		 dbo.bt_AlisMiktar(sto_kod,102,sto_create_date,CAST(GETDATE() AS DATE)) AS [ERÝKLÝ ALIÞ MIK.],
		 dbo.bt_SatisMiktar(sto_kod,102,sto_create_date,CAST(GETDATE() AS DATE)) AS [ERÝKLÝ SATIS MIK.],
		 dbo.bt_AlisMiktar(sto_kod,103,sto_create_date,CAST(GETDATE() AS DATE)) AS [KÜTAHYA ALIÞ MIK.],
		 dbo.bt_SatisMiktar(sto_kod,103,sto_create_date,CAST(GETDATE() AS DATE)) AS [KÜTAHYA SATIS MIK.],
		 dbo.bt_AlisMiktar(sto_kod,104,sto_create_date,CAST(GETDATE() AS DATE)) AS [ÝHSANÝYE ALIÞ MIK.],
		 dbo.bt_SatisMiktar(sto_kod,104,sto_create_date,CAST(GETDATE() AS DATE)) AS [ÝHSANÝYE SATIS MIK.],
		 dbo.bt_AlisMiktar(sto_kod,105,sto_create_date,CAST(GETDATE() AS DATE)) AS [ÝNEGÖL ALIÞ MIK.],
		 dbo.bt_SatisMiktar(sto_kod,105,sto_create_date,CAST(GETDATE() AS DATE)) AS [ÝNEGÖL SATIS MIK.],
		 (dbo.bt_AlisMiktar(sto_kod,101,sto_create_date,CAST(GETDATE() AS DATE))+
		 dbo.bt_AlisMiktar(sto_kod,102,sto_create_date,CAST(GETDATE() AS DATE))+
		 dbo.bt_AlisMiktar(sto_kod,103,sto_create_date,CAST(GETDATE() AS DATE))+
		 dbo.bt_AlisMiktar(sto_kod,104,sto_create_date,CAST(GETDATE() AS DATE)))+
			dbo.bt_AlisMiktar(sto_kod,105,sto_create_date,CAST(GETDATE() AS DATE))		 as [TOPLAM ALIÞ MÝK.],
		 --//Kullanýcý Bilgileri//
        dbo.fn_KullaniciAdi(sto_create_user) AS [Kullanýcý Kodu],
        dbo.fn_KullaniciUzunAdi(sto_create_user) AS [Açan Kullanýcý]
    FROM STOKLAR WITH (NOLOCK)
    WHERE CAST(sto_create_date AS DATE) BETWEEN CAST(@P0 AS DATE) AND CAST(@P1 AS DATE)
    ORDER BY sto_create_date DESC;