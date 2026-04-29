SELECT
        CONVERT(VARCHAR(MAX), tr.sas_evrak_tarih, 104) AS [EVRAK TARÝHÝ],
        CONVERT(VARCHAR(MAX), tr.sas_basla_tarih, 104) AS [SAÞ BAÞ. TARÝHÝ],
        ISNULL(CONVERT(VARCHAR(MAX), tr.sas_bitis_tarih, 104), '') AS [SAÞ BÝT. TARÝHÝ],
        tr.sas_evrak_no_seri AS [EVRAK SERÝ],
        tr.sas_evrak_no_sira AS [EVRAK SIRA],
        tr.sto_kod AS [STOK KOD],
        tr.sto_isim AS [STOK ADI],
        CAST(ROUND((tr.sas_brut_fiyat * (1 - tr.sas_isk_yuzde1 / 100) * (1 - tr.sas_isk_yuzde2 / 100) * (1 - tr.sas_isk_yuzde3 / 100) * (1 - tr.sas_isk_yuzde4 / 100) * (1 - tr.sas_isk_yuzde5 / 100)), 2) AS VARCHAR(MAX)) AS [Bugünkü SAÞ],
        CAST(ROUND((pp.sas_brut_fiyat * (1 - pp.sas_isk_yuzde1 / 100) * (1 - pp.sas_isk_yuzde2 / 100) * (1 - pp.sas_isk_yuzde3 / 100) * (1 - pp.sas_isk_yuzde4 / 100) * (1 - pp.sas_isk_yuzde5 / 100)), 2) AS VARCHAR(MAX)) AS [Önceki SAÞ],
        ROUND(tr.sas_net_alis_kdvli, 2) AS [KDVli NET ALIÞ],
        CAST(dbo.fn_StokSatisFiyati(tr.sto_kod, 1, '', '') AS VARCHAR(MAX)) AS [SATIS FÝYATI],
        CAST( ROUND(
                (
                        CASE
                        WHEN
                                dbo.fn_StokSatisFiyati(tr.sto_kod, 1, '', '') > 0
                        THEN
                                (
                                        CASE
                                        WHEN
                                                dbo.fn_StokSatisFiyati(tr.sto_kod, 1, '', '') > 0
                                        THEN
                                                ((dbo.fn_StokSatisFiyati(tr.sto_kod, 1, '', '')) - (tr.sas_net_alis_kdvli)) / (dbo.fn_StokSatisFiyati(tr.sto_kod, 1, '', '')) * 100
                                        ELSE
                                                0
                                        END)
                        ELSE
                                0
                        END), 2 ) AS VARCHAR(MAX) ) AS [KAR MARJI %]
FROM
        (
                SELECT
                        s.sto_kod,
                        s.sto_isim,
                        ss.sas_evrak_tarih,
                        ss.sas_basla_tarih,
                        ss.sas_bitis_tarih,
                        ss.sas_brut_fiyat,
                        ss.sas_evrak_no_seri,
                        ss.sas_evrak_no_sira,
                        ss.sas_isk_yuzde1,
                        ss.sas_isk_yuzde2,
                        ss.sas_isk_yuzde3,
                        ss.sas_isk_yuzde4,
                        ss.sas_isk_yuzde5,
                        ss.sas_net_alis_kdvli,
                        ROW_NUMBER() OVER (PARTITION BY s.sto_kod ORDER BY ss.sas_evrak_tarih DESC) AS rn
                FROM
                        STOKLAR s JOIN SATINALMA_SARTLARI ss ON s.sto_kod = ss.sas_stok_kod
                WHERE
                        CAST(ss.sas_evrak_tarih AS DATE) BETWEEN CAST(@P0 AS DATE) AND CAST(@P1 AS DATE) ) AS tr LEFT JOIN
        (
                SELECT
                        s.sto_kod,
                        ss.sas_brut_fiyat,
                        ss.sas_evrak_no_seri,
                        ss.sas_evrak_no_sira,
                        ss.sas_isk_yuzde1,
                        ss.sas_isk_yuzde2,
                        ss.sas_isk_yuzde3,
                        ss.sas_isk_yuzde4,
                        ss.sas_isk_yuzde5,
                        ROW_NUMBER() OVER (PARTITION BY s.sto_kod ORDER BY ss.sas_evrak_tarih DESC) AS rn
                FROM
                        STOKLAR s JOIN SATINALMA_SARTLARI ss ON s.sto_kod = ss.sas_stok_kod ) AS pp ON tr.sto_kod = pp.sto_kod
        AND pp.rn = 2
WHERE
        tr.rn = 1
ORDER BY
        tr.sas_evrak_tarih ASC;