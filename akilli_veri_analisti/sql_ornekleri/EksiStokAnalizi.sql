
DECLARE @DepoKodu INT = @unit; 


WITH NegatifStoklar AS (
    SELECT 
        sto_kod AS StokKodu,
        dbo.fn_DepodakiMiktar(sto_kod, @DepoKodu, GETDATE()) AS AnlikStokMiktari
    FROM 
        STOKLAR 
    WHERE 
        dbo.fn_DepodakiMiktar(sto_kod, @DepoKodu, GETDATE()) < 0
),

StokHareketleriKumuletif AS (
    SELECT
        SH.sth_stok_kod AS StokKodu,

        SH.sth_tarih AS HareketTarihi,
        SH.sth_miktar AS HareketMiktari,
        SH.sth_tip AS HareketTipKodu,
        SH.sth_cins AS HareketCinsKodu,
        SH.sth_normal_iade AS NormalIadeKodu,
        SH.sth_evraktip AS EvrakTipKodu,
        SH.sth_giris_depo_no AS GirisDepoNo,
        SH.sth_cikis_depo_no AS CikisDepoNo,
        SH.sth_evrakno_seri AS EvrakNoSeri,
        SH.sth_evrakno_sira AS EvrakNoSira,
        SH.sth_aciklama AS Aciklama,


SUM(
    CASE 
        WHEN SH.sth_giris_depo_no = @DepoKodu AND (SH.sth_tip = 0 OR SH.sth_tip = 2) THEN SH.sth_miktar -- Giriþler POZÝTÝF
        WHEN SH.sth_cikis_depo_no = @DepoKodu AND (SH.sth_tip = 1 OR SH.sth_tip = 2) THEN -SH.sth_miktar -- Çýkýþlar NEGATÝF
        ELSE 0 
    END
)
        OVER (
            PARTITION BY SH.sth_stok_kod 
            ORDER BY SH.sth_tarih, SH.sth_evrakno_seri, SH.sth_evrakno_sira 
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS KumulatifStok
    FROM
        STOK_HAREKETLERI AS SH
    WHERE
        (SH.sth_giris_depo_no = @DepoKodu OR SH.sth_cikis_depo_no = @DepoKodu)
        AND SH.sth_stok_kod IN (SELECT StokKodu FROM NegatifStoklar)   and sh.sth_cins<>9
),


IlkNegatifDusme AS (
    SELECT
        StokKodu,
        HareketTarihi,
        EvrakNoSeri,
        EvrakNoSira,
        ROW_NUMBER() OVER (
            PARTITION BY StokKodu 
            ORDER BY HareketTarihi, EvrakNoSeri, EvrakNoSira
        ) AS RowNum
    FROM 
        StokHareketleriKumuletif
    WHERE 
        KumulatifStok < 0
),


IlkNegatifTarih AS (
    SELECT 
        StokKodu, 

        HareketTarihi AS IlkNegatifDusmeTarihi
    FROM 
        IlkNegatifDusme 
    WHERE 
        RowNum = 1
)


SELECT
    NS.StokKodu,
    S.sto_isim AS StokAdi, 
    NS.AnlikStokMiktari,

    CONVERT(VARCHAR(10), INT.IlkNegatifDusmeTarihi, 104) AS IlkNegatifDusmeTarihi,
    CONVERT(VARCHAR(10), SHK.HareketTarihi, 104) AS HareketTarihi,
    SHK.HareketMiktari,
    SHK.KumulatifStok AS BuHareketSonrasiStok,

    CASE SHK.HareketTipKodu WHEN 0 THEN '0: Giriþ' WHEN 1 THEN '1: Çýkýþ' WHEN 2 THEN '2: Depo Transfer' ELSE 'Bilinmiyor' END AS HareketTipi,

    CASE SHK.HareketCinsKodu
        WHEN 0 THEN 'Toptan' 
        WHEN 6 THEN 'Transfer'
        WHEN 10 THEN '10: Sayým' 
        WHEN 11 THEN '11: Stok Açýlýþ'
        WHEN 1 THEN 'Perakende' 
        WHEN 3 THEN 'Stok Virman' 
        WHEN 4 THEN 'Fire' 
        ELSE CAST(SHK.HareketCinsKodu AS VARCHAR) + ': Diðer'
    END AS HareketCinsi,

    CASE SHK.EvrakTipKodu
        WHEN 0 THEN '0: Depo Çýkýþ Fiþi' 
        WHEN 1 THEN '1: Çýkýþ Ýrsaliyesi' 
        WHEN 2 THEN '2: Depo Transfer Fiþi'
        WHEN 3 THEN '3: Giriþ Faturasý'
        WHEN 4 THEN '4: Çýkýþ Faturasý'
        WHEN 5 THEN '5: Stoklara Ýthalat Masraf Yansýtma Dekontu'
        WHEN 6 THEN '6: Stok Virman Fiþi'
        WHEN 7 THEN '7: Üretim Fiþi'
        WHEN 8 THEN '8: Ýlave Enflasyon Maliyet Fiþi'
        WHEN 9 THEN '9: Stoklara Ýlave Maliyet Yedirme Fiþi'
        WHEN 10 THEN '10: Antrepolardan Mal Millileþtirme Fiþi' 
        WHEN 11 THEN '11: Antrepolar Arasý Transfer Fiþi'
        WHEN 12 THEN '12: Depo Giriþ Fiþi' 
        WHEN 13 THEN '13: Giriþ Ýrsaliyesi' 
        WHEN 14 THEN '14: Fason Giriþ Çýkýþ Fiþi'
        WHEN 15 THEN '15: Depolar Arasý Satýþ Fiþi' 
        WHEN 16 THEN '16: Stok Gider Pusulasý Fiþi' 
        WHEN 17 THEN '17: Depolar Arasý Nakliye Fiþi'
        WHEN 18 THEN '18: Demirbaþa Virman Dekontu'
        ELSE CAST(SHK.EvrakTipKodu AS VARCHAR) + ': TANIMLANMAMIÞ'
    END AS EvrakTipi,
    SHK.GirisDepoNo,
    SHK.CikisDepoNo,

    CASE 
        WHEN IND.RowNum = 1 THEN '*** ÝLK EKSÝ DÜÞÜÞ UYARISI ***' 
        ELSE '' 
    END AS Uyari,
    
    SHK.EvrakNoSeri + '-' + CAST(SHK.EvrakNoSira AS VARCHAR) AS EvrakNumarasi,
    SHK.Aciklama

FROM
    NegatifStoklar AS NS
INNER JOIN
    StokHareketleriKumuletif AS SHK ON SHK.StokKodu = NS.StokKodu
LEFT JOIN 
    IlkNegatifDusme AS IND ON IND.StokKodu = SHK.StokKodu 
          AND IND.HareketTarihi = SHK.HareketTarihi
          AND IND.EvrakNoSeri = SHK.EvrakNoSeri
          AND IND.EvrakNoSira = SHK.EvrakNoSira
INNER JOIN
    IlkNegatifTarih AS INT ON INT.StokKodu = NS.StokKodu 
INNER JOIN
    STOKLAR AS S ON S.sto_kod = NS.StokKodu
ORDER BY
    INT.IlkNegatifDusmeTarihi ASC,
    NS.StokKodu,       
    SHK.HareketTarihi ASC,     
    SHK.EvrakNoSeri, 
    SHK.EvrakNoSira;