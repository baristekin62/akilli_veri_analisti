DECLARE
        @BaslangicTarihi DATE = @P0;
        DECLARE
                @BitisTarihi DATE = @P1;
                WITH DateRange AS
                (
                        SELECT
                                DATEADD(DAY, number, @BaslangicTarihi) AS TARIH
                        FROM
                                master.dbo.spt_values
                        WHERE
                                type   = 'P'
                        AND     number <= DATEDIFF(DAY, @BaslangicTarihi, @BitisTarihi) ),
                MagazaList AS
                (
                        SELECT
                                101        AS MAGNO,
                                'ATAEVLER' AS Magaza_Adi UNION ALL
                        SELECT
                                102,
                                'ERIKLI' UNION ALL
                        SELECT
                                103,
                                'KUTAHYA' UNION ALL
                        SELECT
                                104,
                                'IHSANIYE' UNION ALL
                        SELECT
                                105,
                                'INEGOL'),
                MagazaDates AS
                (
                        SELECT
                                ml.MAGNO     ,
                                ml.Magaza_Adi,
                                d.TARIH
                        FROM
                                MagazaList ml CROSS JOIN DateRange d ),
                SatTM_Agg AS
                (
                        SELECT
                                s10.MAGNO                             ,
                                CONVERT(DATE, s10.TARIH, 104) AS Tarih,
                                SUM(
                                        CASE
                                        WHEN
                                                s10.ISLEM = '0'
                                        THEN
                                                (s10.BRUTTUT - s10.KDVTUT) - (
                                                        CASE
                                                        WHEN
                                                                s10.BELGETIP IN ('2','6')
                                                        THEN
                                                                s10.BRUTTUT - s10.KDVTUT
                                                        ELSE
                                                                0
                                                        END)
                                        ELSE
                                                0
                                        END ) - SUM(
                                        CASE
                                        WHEN
                                                s10.ISLEM = '0'
                                        THEN
                                                CASE
                                                WHEN
                                                        s10.BELGETIP IN ('2','6')
                                                THEN
                                                        s10.BRUTTUT - s10.KDVTUT
                                                ELSE
                                                        0
                                                END
                                        ELSE
                                                0
                                        END ) AS Net_Tutar
                        FROM
                                [GRFARKSERVER].[PosBack].[dbo].[SATTM010] s10
                        WHERE
                                CONVERT(DATE, s10.TARIH, 104) BETWEEN @BaslangicTarihi AND @BitisTarihi
                        AND     s10.MAGNO IN (101,102,103,104,105)
                        GROUP BY
                                s10.MAGNO,
                                CONVERT(DATE, s10.TARIH, 104) ),
                SatTD_Agg AS
                (
                        SELECT
                                s11.MAGNO                                                                                     ,
                                CONVERT(DATE, s11.TARIH, 104)                                                         AS Tarih,
                                COUNT(DISTINCT CONCAT(s11.TARIH, '_', s11.KASANO, '_', s11.PFISNO, '_', s11.KASIYER)) AS Musteri_Sayisi
                        FROM
                                [GRFARKSERVER].[PosBack].[dbo].[SATTD011] s11
                        WHERE
                                CONVERT(DATE, s11.TARIH, 104) BETWEEN @BaslangicTarihi AND @BitisTarihi
                        AND     s11.SNO    > 0
                        AND     s11.ISLEMB = 0
                        AND     s11.MAGNO IN (101,102,103,104,105)
                                --AND s11.STKKOD NOT IN ('2200000933416', '205001', '2050000274268', '2050000175473', '8697417891547')
                        GROUP BY
                                s11.MAGNO,
                                CONVERT(DATE, s11.TARIH, 104) )
                SELECT
                        md.TARIH                                      ,
                        md.Magaza_Adi                                 ,
                        ISNULL(s1.Net_Tutar, 0)      AS Net_Tutar     ,
                        ISNULL(s2.Musteri_Sayisi, 0) AS Musteri_Sayisi,
                        CASE
                        WHEN
                                ISNULL(s2.Musteri_Sayisi, 0) = 0
                        THEN
                                0
                        ELSE
                                s1.Net_Tutar / s2.Musteri_Sayisi
                        END AS Ortalama_Sepet
                FROM
                        MagazaDates md LEFT JOIN SatTM_Agg s1 ON md.MAGNO = s1.MAGNO
                        AND md.TARIH                                      = s1.Tarih LEFT JOIN SatTD_Agg s2 ON md.MAGNO = s2.MAGNO
                        AND md.TARIH                                      = s2.Tarih
                ORDER BY
                        md.TARIH,
                        CASE
                        WHEN
                                md.Magaza_Adi = 'ATAEVLER'
                        THEN
                                1
                        WHEN
                                md.Magaza_Adi = 'ERIKLI'
                        THEN
                                2
                        WHEN
                                md.Magaza_Adi = 'KUTAHYA'
                        THEN
                                3
                        WHEN
                                md.Magaza_Adi = 'IHSANIYE'
                        THEN
                                4
						 WHEN
                                md.Magaza_Adi = 'INEGOL'
                        THEN
                                5
                        END;