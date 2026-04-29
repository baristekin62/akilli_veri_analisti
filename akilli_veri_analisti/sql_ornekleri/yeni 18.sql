USE [MikroDB_V16_OZEN_GROSS]
GO
/****** Object:  StoredProcedure [dbo].[sp_GunlukCiroRaporu]    Script Date: 23.06.2025 15:32:28 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[sp_GunlukCiroRaporu]
AS
BEGIN
    DECLARE @BaslangicTarihi DATE = CONVERT(DATE, GETDATE()) -- Today at midnight
    DECLARE @BitisTarihi DATE = DATEADD(DAY, 1, @BaslangicTarihi) -- Next day at midnight

    -- Geçici tablo oluştur
    CREATE TABLE #GunlukCiroRaporu (
        TARIH VARCHAR(MAX),
        Magaza_Adi VARCHAR(MAX),
        Net_Tutar DECIMAL(18,2),
        Hedef DECIMAL(18,2),
        Hedef_Gerceklesme_Orani DECIMAL(10,2),
        Musteri_Sayisi INT,
        Ortalama_Sepet DECIMAL(18,2)
    );

    ;WITH DateRange AS (
        SELECT @BaslangicTarihi AS TARIH -- Just get the single day
    ),
    MagazaList AS (
        SELECT 101 AS MAGNO, 'ATAEVLER' AS Magaza_Adi UNION ALL
        SELECT 102, 'ERIKLI' UNION ALL
        SELECT 103, 'KUTAHYA' UNION ALL
        SELECT 104, 'IHSANIYE' 
    ),
    MagazaDates AS (
        SELECT ml.MAGNO, ml.Magaza_Adi, d.TARIH
        FROM MagazaList ml CROSS JOIN DateRange d
    ),
    SatTM_Agg AS (
        SELECT
            s10.MAGNO,
            CONVERT(DATE, s10.TARIH, 104) AS Tarih,
             SUM(CASE
                    WHEN s10.ISLEM = '0' THEN (s10.BRUTTUT - s10.KDVTUT)
                    ELSE 0
                END) - SUM(CASE
                    WHEN s10.ISLEM = '0' AND s10.BELGETIP IN ('2') THEN (s10.BRUTTUT - s10.KDVTUT)+(Case when BELGETIP = '2' then 1 else 0 end * (BRUTTUT-KDVTUT))
                    ELSE 0
                END) AS Net_Tutar
        FROM [GRFARKSERVER].[PosBack].[dbo].[SATTM010] s10
        WHERE CONVERT(DATE, s10.TARIH, 104) = @BaslangicTarihi
          AND s10.MAGNO IN (101,102,103,104)
        GROUP BY s10.MAGNO, CONVERT(DATE, s10.TARIH, 104)
    ),
    SatTD_Agg AS (
        SELECT
            s10.MAGNO,
            CONVERT(DATE, s10.TARIH, 104) AS Tarih,
            COUNT(s10.PFISNO) AS Musteri_Sayisi
        FROM [GRFARKSERVER].[PosBack].[dbo].[SATTM010] s10
        WHERE CONVERT(DATE, s10.TARIH, 104) = @BaslangicTarihi
          AND s10.MAGNO IN (101,102,103,104)
          AND s10.BELGETIP IN ('EA','EF','2')
          AND s10.ISLEM = 0
        GROUP BY s10.MAGNO, CONVERT(DATE, s10.TARIH, 104)
    ),
    Hedef AS (
        SELECT 
            ktgh_date as Hedef_Tarih,
            ktgh_Store as Hedef_Magaza,
            CAST(ROUND(SUM(ktgh_Amount), 0) AS INT) AS Hedef
        FROM KATEGORI_HEDEFLERI hd
        WHERE ktgh_Date = @BaslangicTarihi
        GROUP BY ktgh_date, ktgh_Store
    )
    
    INSERT INTO #GunlukCiroRaporu
    SELECT
        CONVERT(VARCHAR(MAX), md.TARIH, 104),
        md.Magaza_Adi,
        ISNULL(s1.Net_Tutar, 0),
        ISNULL(hd.Hedef, 0),
        CAST(
            CASE
                WHEN ISNULL(hd.Hedef, 0) = 0 THEN 0
                ELSE ROUND((ISNULL(s1.Net_Tutar, 0) / hd.Hedef) * 100, 2)
            END AS DECIMAL(10,2)),
        ISNULL(s2.Musteri_Sayisi, 0),
        CASE
            WHEN ISNULL(s2.Musteri_Sayisi, 0) = 0 THEN 0
            ELSE ISNULL(s1.Net_Tutar, 0) / s2.Musteri_Sayisi
        END
    FROM MagazaDates md
    LEFT JOIN SatTM_Agg s1 ON md.MAGNO = s1.MAGNO AND md.TARIH = s1.Tarih
    LEFT JOIN SatTD_Agg s2 ON md.MAGNO = s2.MAGNO AND md.TARIH = s2.Tarih
    LEFT JOIN Hedef hd ON hd.Hedef_Tarih = md.TARIH AND hd.Hedef_Magaza = md.MAGNO
    ORDER BY md.TARIH,
        CASE md.Magaza_Adi
            WHEN 'ATAEVLER' THEN 1
            WHEN 'ERIKLI' THEN 2
            WHEN 'KUTAHYA' THEN 3
            WHEN 'IHSANIYE' THEN 4
            ELSE 5
        END;

    -- Calculate summary statistics
    DECLARE @ToplamCiro DECIMAL(18,2)
    DECLARE @ToplamHedef DECIMAL(18,2)
    DECLARE @ToplamMusteri INT
    DECLARE @GenelOrtalamaSepet DECIMAL(18,2)
    DECLARE @GenelHedefGerceklesme DECIMAL(10,2)
    
    SELECT 
        @ToplamCiro = SUM(Net_Tutar),
        @ToplamHedef = SUM(Hedef),
        @ToplamMusteri = SUM(Musteri_Sayisi),
        @GenelOrtalamaSepet = CASE 
                                WHEN SUM(Musteri_Sayisi) = 0 THEN 0 
                                ELSE SUM(Net_Tutar) / SUM(Musteri_Sayisi) 
                              END,
        @GenelHedefGerceklesme = CASE
                                WHEN SUM(Hedef) = 0 THEN 0
                                ELSE ROUND((SUM(Net_Tutar) / SUM(Hedef)) * 100, 2)
                              END
    FROM #GunlukCiroRaporu;

    -- HTML Body oluştur
    DECLARE @body NVARCHAR(MAX) = N'
    <html>
    <head>
        <style>
            table { border-collapse: collapse; width: 100%; }
            th, td { border: 1px solid black; padding: 8px; text-align: left; }
            th { background-color: #cce5ff; }
            .no-data { color: #999; font-style: italic; }
            .summary-row { font-weight: bold; background-color: #e6f3ff; }
            .positive { color: green; }
            .negative { color: red; }
        </style>
    </head>
    <body>
        <h2>Günlük Ciro Raporu</h2>
        <table>
            <tr>
                <th>Tarih</th>
                <th>Mağaza</th>
                <th>Net Tutar (₺)</th>
                <th>Hedef (₺)</th>
                <th>Hedef Gerçekleşme (%)</th>
                <th>Müşteri Sayısı</th>
                <th>Ortalama Sepet (₺)</th>
            </tr>';

    -- HTML içeriği doldur (mağaza verileri)
    SELECT @body = @body + '
            <tr>
                <td>' + TARIH + '</td>
                <td>' + Magaza_Adi + '</td>
                <td>' + CASE WHEN Net_Tutar = 0 THEN '<span class="no-data">Veri yok</span>' ELSE FORMAT(Net_Tutar, 'N2', 'tr-TR') END + '</td>
                <td>' + CASE WHEN Hedef = 0 THEN '<span class="no-data">Veri yok</span>' ELSE FORMAT(Hedef, 'N2', 'tr-TR') END + '</td>
                <td class="' + CASE WHEN Hedef_Gerceklesme_Orani >= 100 THEN 'positive' ELSE 'negative' END + '">' + 
                    CASE WHEN Hedef_Gerceklesme_Orani = 0 THEN '<span class="no-data">Veri yok</span>' ELSE FORMAT(Hedef_Gerceklesme_Orani, 'N2', 'tr-TR') + '%' END + '</td>
                <td>' + CASE WHEN Musteri_Sayisi = 0 THEN '<span class="no-data">Veri yok</span>' ELSE CAST(Musteri_Sayisi AS VARCHAR) END + '</td>
                <td>' + CASE WHEN Ortalama_Sepet = 0 THEN '<span class="no-data">Veri yok</span>' ELSE FORMAT(Ortalama_Sepet, 'N2', 'tr-TR') END + '</td>
            </tr>'
    FROM #GunlukCiroRaporu;

    -- Toplam satırını ekle
    SET @body = @body + '
            <tr class="summary-row">
                <td colspan="2"><strong>TOPLAM</strong></td>
                <td>' + FORMAT(@ToplamCiro, 'N2', 'tr-TR') + '</td>
                <td>' + FORMAT(@ToplamHedef, 'N2', 'tr-TR') + '</td>
                <td class="' + CASE WHEN @GenelHedefGerceklesme >= 100 THEN 'positive' ELSE 'negative' END + '">' + FORMAT(@GenelHedefGerceklesme, 'N2', 'tr-TR') + '%</td>
                <td>' + CAST(@ToplamMusteri AS VARCHAR) + '</td>
                <td>' + FORMAT(@GenelOrtalamaSepet, 'N2', 'tr-TR') + '</td>
            </tr>';

    SET @body = @body + '</table></body></html>';

    -- Mail gönder
    EXEC msdb.dbo.sp_send_dbmail
        @profile_name = 'SqlRapor',
        @recipients = 'ismailkarvan@ozengross.com;mehmetmamis@ozengross.com', -- Buraya ana alıcıları yazabilirsiniz
        @copy_recipients = 'onurozen@ozengross.com', -- İsteğe bağlı
        @blind_copy_recipients = 'baristekin@ozengross.com',
        @subject = 'Günlük Ciro Raporu',
        @body = @body,
        @body_format = 'HTML';

    DROP TABLE #GunlukCiroRaporu;
END;