-- ##############################
-- # PARAMETRELER (Türkçe Ýfadeler Kullanýlmýþtýr)
-- ##############################
DECLARE @BaslangicTarihi DATE = '2025-01-01';
DECLARE @AnalizTarihi DATE = CAST(GETDATE() AS DATE);
DECLARE @30GunOnce DATE = DATEADD(DAY, -30, @AnalizTarihi);
DECLARE @60GunOnce DATE = DATEADD(DAY, -60, @AnalizTarihi);
DECLARE @90GunOnce DATE = DATEADD(DAY, -90, @AnalizTarihi);

-- KRÝTÝK EÞÝKLER
DECLARE @StokGunKritikEsik INT = 7;
DECLARE @StokGunFazlaEsik INT = 90;
DECLARE @YeniTukenmisGunSayisi INT = 15;
DECLARE @UzunSureSatmayanGunSayisi INT = 60;
DECLARE @HizliSatisEsigi FLOAT = 0.5;
DECLARE @YuksekDevirEsik FLOAT = 15.0;
DECLARE @YukariTrendEsik FLOAT = 25.0;
DECLARE @DususTrendiEsik FLOAT = -30.0;

-- SATIÞ SIKLIÐI EÞÝKLERÝ
DECLARE @YuksekSatisSikligiEsik FLOAT = 70.0;
DECLARE @DusukSatisSikligiEsik FLOAT = 30.0;

-- ##############################
-- # ANA VERÝ KÜMELERÝ (CTEs) - Önceki kodunuzla ayný mantýkta ilerler
-- ##############################

WITH SatisVerileri AS (
    SELECT
        sth_stok_kod,
        CASE
            WHEN sth_cins = 0 AND sth_tip IN (0, 2) THEN sth_giris_depo_no
            WHEN sth_cins = 1 AND sth_tip = 1 THEN sth_cikis_depo_no
            ELSE NULL
        END AS dep_no,
        sth_tarih,
        CASE WHEN sth_tarih BETWEEN @30GunOnce AND @AnalizTarihi AND sth_cins = 1 THEN sth_miktar ELSE 0 END AS Son30GunSatis,
        CASE WHEN sth_tarih BETWEEN @60GunOnce AND @30GunOnce AND sth_cins = 1 THEN sth_miktar ELSE 0 END AS Onceki30GunSatis,
        CASE WHEN sth_tarih BETWEEN @90GunOnce AND @60GunOnce AND sth_cins = 1 THEN sth_miktar ELSE 0 END AS Onceki60GunSatis,
        CASE WHEN sth_cins = 0 THEN sth_miktar ELSE 0 END AS TarihselAlis,
        CASE WHEN sth_cins = 1 THEN sth_miktar ELSE 0 END AS TarihselSatis
    FROM STOK_HAREKETLERI WITH (NOLOCK)
    WHERE sth_tarih <= @AnalizTarihi
      AND (sth_giris_depo_no IN (101, 102, 103, 104,105) OR sth_cikis_depo_no IN (101, 102, 103, 104,105))
      AND sth_tip IN (0, 1, 2)
),

SatisOzet AS (
    SELECT
        sth_stok_kod, dep_no,
        SUM(Son30GunSatis) AS Son30GunSatis,
        SUM(Onceki30GunSatis) AS Onceki30GunSatis,
        SUM(Onceki60GunSatis) AS Onceki60GunSatis,
        SUM(TarihselAlis) AS TarihselAlis,
        SUM(TarihselSatis) AS TarihselSatis,
        COUNT(DISTINCT CASE WHEN Son30GunSatis > 0 THEN sth_tarih END) AS Son30GunSatisGunSayisi
    FROM SatisVerileri
    WHERE dep_no IS NOT NULL
    GROUP BY sth_stok_kod, dep_no
),

Magazalar AS (
    SELECT 101 AS dep_no, 'ATAEVLER' AS dep_isim, 'A' AS bolge
    UNION ALL SELECT 102, 'ERÝKLÝ', 'B'
    UNION ALL SELECT 103, 'KÜTAHYA', 'C'
    UNION ALL SELECT 104, 'ÝHSANÝYE', 'D'
	UNION ALL SELECT 105, 'ÝNEGÖL', 'E'
),

GelismisPerformansMetrikleri AS (
    SELECT
        m.dep_isim, m.bolge, m.dep_no,
        s.sto_kod, s.sto_isim, s.sto_create_date, s.sto_create_user,
        ISNULL(dbo.fn_DepodakiMiktar(s.sto_kod, m.dep_no, @AnalizTarihi), 0) AS MevcutStok,
        ISNULL(o.Son30GunSatis, 0) AS Son30GunSatis,
        ISNULL(o.Onceki30GunSatis, 0) AS Onceki30GunSatis,
        ISNULL(o.Son30GunSatisGunSayisi, 0) AS Son30GunSatisGunSayisi,
        ISNULL(o.TarihselAlis, 0) AS TarihselAlis,
        ISNULL(o.TarihselSatis, 0) AS TarihselSatis,
        dbo.fn_AHZ_SonSatisTarihi(s.sto_kod, m.dep_no) AS SonSatisTarihi,
        DATEDIFF(DAY, s.sto_create_date, @AnalizTarihi) AS UrunYasi,
        DATEDIFF(DAY, ISNULL(dbo.fn_AHZ_SonSatisTarihi(s.sto_kod, m.dep_no), s.sto_create_date), @AnalizTarihi) AS SonSatisdanGecenGun,
        CAST(ISNULL(o.Son30GunSatis, 0) AS FLOAT) / 30.0 AS GunlukOrtalamaSatis,
        CASE
            WHEN ISNULL(o.Onceki30GunSatis, 0) = 0 AND ISNULL(o.Son30GunSatis, 0) > 0 THEN 100.0
            WHEN ISNULL(o.Onceki30GunSatis, 0) = 0 THEN 0
            ELSE ROUND(((ISNULL(o.Son30GunSatis, 0) - ISNULL(o.Onceki30GunSatis, 0)) * 100.0) / o.Onceki30GunSatis, 2)
        END AS SatisTrendi,
        CASE
            WHEN ISNULL(dbo.fn_DepodakiMiktar(s.sto_kod, m.dep_no, @AnalizTarihi), 0) <= 0 THEN 0
            WHEN ISNULL(o.Son30GunSatis, 0) > 0 THEN ROUND((ISNULL(dbo.fn_DepodakiMiktar(s.sto_kod, m.dep_no, @AnalizTarihi), 0) * 30.0) / o.Son30GunSatis, 1)
            WHEN ISNULL(o.Onceki30GunSatis, 0) > 0 THEN ROUND((ISNULL(dbo.fn_DepodakiMiktar(s.sto_kod, m.dep_no, @AnalizTarihi), 0) * 30.0) / o.Onceki30GunSatis, 1)
            ELSE 999.0
        END AS StokYeterlilikGunu,
        ROUND(
            CASE
                WHEN ISNULL(o.TarihselAlis, 0) > 0 AND DATEDIFF(DAY, s.sto_create_date, @AnalizTarihi) > 0
                THEN (ISNULL(o.TarihselSatis, 0) * 365.0) / (ISNULL(o.TarihselAlis, 0) + ISNULL(dbo.fn_DepodakiMiktar(s.sto_kod, m.dep_no, @AnalizTarihi), 0) / 2.0)
                ELSE 0
            END, 2
        ) AS StokDevirHizi,
        ROUND((CAST(ISNULL(o.Son30GunSatisGunSayisi, 0) AS FLOAT) / 30.0) * 100, 1) AS SatisSikligiYuzdesi,
        ISNULL(o.Son30GunSatis, 0) AS SatisValue
    FROM STOKLAR AS s WITH (NOLOCK)
    CROSS JOIN Magazalar m
    LEFT JOIN SatisOzet AS o ON s.sto_kod = o.sth_stok_kod AND m.dep_no = o.dep_no
    WHERE CAST(s.sto_create_date AS DATE) >= @BaslangicTarihi
      AND (ISNULL(dbo.fn_DepodakiMiktar(s.sto_kod, m.dep_no, @AnalizTarihi), 0) != 0 OR ISNULL(o.TarihselAlis, 0) != 0 OR ISNULL(o.TarihselSatis, 0) != 0)
),

ABCAnaliz AS (
    SELECT
        *,
        CASE
            WHEN PERCENT_RANK() OVER (PARTITION BY dep_isim ORDER BY SatisValue DESC) <= 0.2 THEN 'A'
            WHEN PERCENT_RANK() OVER (PARTITION BY dep_isim ORDER BY SatisValue DESC) <= 0.5 THEN 'B'
            ELSE 'C'
        END AS ABCKategorisi,
        -- ** DURUM ANALÝZÝ HESAPLAMASI (Nihai Karar Aðacý) **
        CASE
            WHEN MevcutStok < 0 THEN '!!! KRÝTÝK: HATALI STOK (Sayým Gerekli)'
            WHEN MevcutStok <= 0 AND (GunlukOrtalamaSatis >= @HizliSatisEsigi OR SatisSikligiYuzdesi >= @YuksekSatisSikligiEsik) AND SonSatisdanGecenGun <= @YeniTukenmisGunSayisi
            THEN '!!! ACÝL: SICAK FIRSAT (Tükendi, Yüksek Talep)'
            WHEN MevcutStok <= 0 AND SatisSikligiYuzdesi < @DusukSatisSikligiEsik AND SatisTrendi > 0 AND Onceki30GunSatis = 0 AND SonSatisdanGecenGun <= @UzunSureSatmayanGunSayisi
            THEN 'TAKÝP: TÜKENDÝ (Yeni Baþlangýç/Düzensiz Talep)'
            WHEN MevcutStok <= 0 AND Onceki30GunSatis > 0 AND SatisTrendi < 0 AND SonSatisdanGecenGun <= @UzunSureSatmayanGunSayisi
            THEN 'KRÝTÝK: TÜKENDÝ (Düþüþ Trendi Yanýltmasý Olasý)'
            WHEN StokYeterlilikGunu > 0 AND StokYeterlilikGunu <= @StokGunKritikEsik AND MevcutStok > 0 AND SatisSikligiYuzdesi >= @YuksekSatisSikligiEsik
            THEN '!!! KRÝTÝK STOK (ACÝL TEDARÝK GEREKÝYOR)'
            WHEN StokYeterlilikGunu > 0 AND StokYeterlilikGunu <= @StokGunKritikEsik AND MevcutStok > 0
            THEN ' KRÝTÝK STOK (Tükenme Riski)'
            WHEN StokDevirHizi >= @YuksekDevirEsik AND SatisSikligiYuzdesi >= @YuksekSatisSikligiEsik
            THEN 'YÜKSEK PERFORMANS (Hýzlý Devir ve Sürekli)'
            WHEN UrunYasi <= 30 THEN 'YENÝ ÜRÜN (30 Gün Altý - Takipte)'
            WHEN SatisTrendi > @YukariTrendEsik AND UrunYasi > 30 THEN ' GÜÇLÜ TREND (Satýþlar Artýyor)'
            WHEN MevcutStok > 0 AND StokYeterlilikGunu >= @StokGunFazlaEsik AND SatisSikligiYuzdesi < @DusukSatisSikligiEsik
            THEN '!!! RÝSKLÝ: ATIL STOK (Düzensiz Satýþ + Fazla Stok)'
            WHEN MevcutStok > 0 AND StokYeterlilikGunu >= @StokGunFazlaEsik
            THEN ' FAZLA STOK (Yüksek Yeterlilik Günü)'
            WHEN SatisTrendi < @DususTrendiEsik AND UrunYasi > 30 AND MevcutStok > 0
            THEN ' DÜÞÜÞ TRENDÝ (Stokta Varken Satýþ Azalýyor)'
            WHEN MevcutStok <= 0 AND SonSatisdanGecenGun > @UzunSureSatmayanGunSayisi AND Onceki30GunSatis = 0
            THEN ' ÖLÜMCÜL (Tükendi ve Satmýyordu)'
            ELSE 'STANDART PERFORMANS'
        END AS DurumAnalizi,
        -- ** ÖNERÝLEN AKSÝYON HESAPLAMASI **
        CASE
            WHEN MevcutStok < 0 THEN 'ACÝL: Stok sayýmý ve düzeltme yapýn'
            WHEN MevcutStok <= 0 AND (GunlukOrtalamaSatis >= @HizliSatisEsigi OR SatisSikligiYuzdesi >= @YuksekSatisSikligiEsik) THEN 'ACÝL TEDARÝK: Hýzla sipariþ verin / Transfer planlayýn'
            WHEN StokYeterlilikGunu <= @StokGunKritikEsik AND MevcutStok > 0 AND SatisSikligiYuzdesi >= @YuksekSatisSikligiEsik THEN 'YÜKSEK ÖNCELÝK: Tedarik veya Transfer Planlamasý yapýn'
            WHEN StokYeterlilikGunu <= @StokGunKritikEsik AND MevcutStok > 0 THEN 'Tedarik veya Transfer Planlamasý yapýn'
            WHEN StokYeterlilikGunu >= @StokGunFazlaEsik AND SatisSikligiYuzdesi < @DusukSatisSikligiEsik THEN 'ACÝL: Promosyon, Ýndirim veya Transferle Stok Eritme (Atýl Risk)'
            WHEN StokYeterlilikGunu >= @StokGunFazlaEsik THEN 'Görünürlüðü artýrýn, promosyon düþünün'
            WHEN SatisTrendi < @DususTrendiEsik AND UrunYasi > 30 AND MevcutStok > 0 THEN 'Satýþ stratejisini ve fiyatý gözden geçirin'
            WHEN MevcutStok <= 0 AND SonSatisdanGecenGun > @UzunSureSatmayanGunSayisi AND Onceki30GunSatis = 0 THEN 'Stoktan Düþme/Ýmha/Merkeze Transfer kararý alýn'
            ELSE 'Normal takip / Yeniden sipariþ'
        END AS OnerilenAksiyon
    FROM GelismisPerformansMetrikleri
),

-- ##############################
-- # YORUM VE AÇIKLAMA METÝNLERÝ
-- ##############################
AksiyonAciklamalari AS (
    SELECT '!!! KRÝTÝK: HATALI STOK (Sayým Gerekli)' AS DurumAnalizi, 'Stoklar negatif deðerdedir. Kaydi ve fiziksel envanterde ciddi bir tutarsýzlýk var. Acil sayým ve düzeltme gereklidir.' AS AciklamaMetni
    UNION ALL SELECT '!!! ACÝL: SICAK FIRSAT (Tükendi, Yüksek Talep)', 'Ürün, yüksek ve sürekli talep gösterirken tükenmiþtir. Her geçen gün kayýp satýþ demektir. En kýsa sürede tedarik saðlanmalýdýr.'
    UNION ALL SELECT 'TAKÝP: TÜKENDÝ (Yeni Baþlangýç/Düzensiz Talep)', 'Ürün C kategorisindedir ve Satýþ Sýklýðý düþüktür (%' + CAST(@DusukSatisSikligiEsik AS VARCHAR) + ' altý). Trend pozitif olsa da hacim düþüktür. Küçük bir stok ile yenilenmeli ve sonraki ay performansý yakýndan izlenmelidir.'
    UNION ALL SELECT 'KRÝTÝK: TÜKENDÝ (Düþüþ Trendi Yanýltmasý Olasý)', 'Mevcut düþüþ trendi, ürünün stoklarýnýn bitmesinden kaynaklanýyor olabilir. Gerçek talep kaybý olup olmadýðý detaylý incelenmeli ve stok seviyesi gözden geçirilmelidir.'
    UNION ALL SELECT '!!! KRÝTÝK STOK (ACÝL TEDARÝK GEREKÝYOR)', 'Ürün neredeyse her gün satýlmaktadýr (Sýklýk %' + CAST(@YuksekSatisSikligiEsik AS VARCHAR) + ' üzeri) ve stoðu ' + CAST(@StokGunKritikEsik AS VARCHAR) + ' günden azdýr. Tükenme riski yüksek satýþ kaybý demektir, acil tedarik planý devreye alýnmalýdýr.'
    UNION ALL SELECT ' KRÝTÝK STOK (Tükenme Riski)', 'Stok yeterlilik günü ' + CAST(@StokGunKritikEsik AS VARCHAR) + ' günün altýndadýr. Tükenme riski baþlamýþtýr. Tedarik süreçleri baþlatýlmalýdýr.'
    UNION ALL SELECT 'YÜKSEK PERFORMANS (Hýzlý Devir ve Sürekli)', 'Ürün hem hýzlý satýlmakta hem de sürekli (Sýklýk %' + CAST(@YuksekSatisSikligiEsik AS VARCHAR) + ' üzeri) talep görmektedir. Stok seviyesi maksimum verimlilik için optimize edilmelidir.'
    UNION ALL SELECT 'YENÝ ÜRÜN (30 Gün Altý - Takipte)', 'Ürünün yaþý ' + CAST(30 AS VARCHAR) + ' günden azdýr. Ýlk performansýný göstermektedir. Satýþ sýklýðý ve trendi yakýndan takip edilmelidir.'
    UNION ALL SELECT ' GÜÇLÜ TREND (Satýþlar Artýyor)', 'Ürün ' + CAST(@YukariTrendEsik AS VARCHAR) + ' oranýnýn üzerinde yükseliþ trendindedir. Satýþ ve pazarlama faaliyetleri desteklenerek bu trend sürdürülmelidir.'
    UNION ALL SELECT '!!! RÝSKLÝ: ATIL STOK (Düzensiz Satýþ + Fazla Stok)', 'Stok, ' + CAST(@StokGunFazlaEsik AS VARCHAR) + ' günden fazla yetecek seviyededir ve talep çok düzensizdir (Sýklýk %' + CAST(@DusukSatisSikligiEsik AS VARCHAR) + ' altý). Stok eritme için acil ve agresif aksiyonlar gereklidir.'
    UNION ALL SELECT ' FAZLA STOK (Yüksek Yeterlilik Günü)', 'Stok, ' + CAST(@StokGunFazlaEsik AS VARCHAR) + ' günden fazla yetecek seviyededir. Promosyon veya transfer ile stok maliyeti düþürülmelidir.'
    UNION ALL SELECT ' DÜÞÜÞ TRENDÝ (Stokta Varken Satýþ Azalýyor)', 'Stok mevcutken satýþlar %' + CAST(@DususTrendiEsik AS VARCHAR) + ' altýnda seyrediyor. Ürünün rekabet gücü veya fiyat/performansý gözden geçirilmelidir.'
    UNION ALL SELECT ' ÖLÜMCÜL (Tükendi ve Satmýyordu)', 'Ürün zaten ' + CAST(@UzunSureSatmayanGunSayisi AS VARCHAR) + ' günden fazla süredir satýlmýyordu. Artýk tükenmiþtir. Yeniden sipariþ verilmemeli, envanterden düþülmelidir.'
    UNION ALL SELECT 'STANDART PERFORMANS', 'Ürünün performansý istikrarlýdýr veya net bir aciliyet/fýrsat durumu yoktur. Rutin takip ve standart sipariþ prosedürleri uygulanmalýdýr.'
)

-- ##############################
-- # NÝHAÝ RAPOR VE ÇIKTI
-- ##############################
SELECT
    a.dep_isim AS [Maðaza Adý],
    a.sto_kod AS [Stok Kodu],
    a.sto_isim AS [Stok Adý],
    a.ABCKategorisi AS [ABC Kategori],
    a.DurumAnalizi AS [Durum Analizi],
    a.OnerilenAksiyon AS [Önerilen Aksiyon],
    ac.AciklamaMetni AS [Açýklama], -- YENÝ AÇIKLAMA KOLONU EKLENDÝ

    -- Sayýsal Veriler
    a.MevcutStok AS [Mevcut Stok],
    a.Son30GunSatis AS [Son 30 Gün Satýþ],
    a.Onceki30GunSatis AS [Önceki 30 Gün Satýþ],
    a.SatisTrendi AS [Satýþ Trendi %],
    CONVERT(VARCHAR, a.SonSatisTarihi, 104) AS [Son Satýþ Tarihi],
    a.SonSatisdanGecenGun AS [Son Satýþtan Gün],
    a.StokYeterlilikGunu AS [Stok Yeterlilik Günü],
    a.SatisSikligiYuzdesi AS [Satýþ Sýklýðý %],
    a.StokDevirHizi AS [Yýllýk Stok Devir Hýzý],
    a.UrunYasi AS [Ürün Yaþý (Gün)]

FROM ABCAnaliz a
INNER JOIN AksiyonAciklamalari ac ON a.DurumAnalizi = ac.DurumAnalizi -- Açýklamalar burada birleþtirilir
WHERE a.UrunYasi > 7
ORDER BY
    a.dep_isim,
    -- Önceliklendirme
    CASE
        WHEN a.DurumAnalizi = '!!! KRÝTÝK: HATALI STOK (Sayým Gerekli)' THEN 1
        WHEN a.DurumAnalizi LIKE '!!! ACÝL:%' THEN 2
        WHEN a.DurumAnalizi LIKE '!!! KRÝTÝK STOK%' THEN 3
        WHEN a.DurumAnalizi LIKE 'KRÝTÝK:%' THEN 4
        WHEN a.DurumAnalizi LIKE '!!! RÝSKLÝ:%' THEN 5
        ELSE 6
    END,
    a.SatisTrendi DESC;