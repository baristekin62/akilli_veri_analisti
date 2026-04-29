WITH SAS AS (
    SELECT
        sas_stok_kod,
        sas_basla_tarih,
        sas_satis_fiyat,
        sas_cari_kod
    FROM SATINALMA_SARTLARI
)

SELECT 
    CONVERT(varchar(max), ss.sth_tarih, 104) AS Tarih,

    --// TÝP //--
    CASE 
        WHEN ss.sth_tip = 0 THEN 'Giriþ'
        WHEN ss.sth_tip = 1 THEN 'Çýkýþ'
        WHEN ss.sth_tip = 2 THEN 'Depo Transfer'
        ELSE ''
    END AS Hareket_Tipi,

    --// CÝNS //--
    CASE 
        WHEN SS.sth_cins = 0 THEN 'Toptan'
        WHEN SS.sth_cins = 1 THEN 'Perakende'
        WHEN SS.sth_cins = 2 THEN 'Dýþ Ticaret'
        WHEN SS.sth_cins = 3 THEN 'Stok Virman'
        WHEN SS.sth_cins = 4 THEN 'Fire'
        WHEN SS.sth_cins = 5 THEN 'Sarf'
        WHEN SS.sth_cins = 6 THEN 'Transfer'
        WHEN SS.sth_cins = 7 THEN 'Üretim'
        WHEN SS.sth_cins = 8 THEN 'Fason'
        WHEN SS.sth_cins = 9 THEN 'Deðer Farký Faturasý'
        WHEN SS.sth_cins = 10 THEN 'Sayým'
        WHEN SS.sth_cins = 11 THEN 'Stok Açýlýþ'
        WHEN SS.sth_cins = 12 THEN 'Ýthalat-Ýhracat'
        WHEN SS.sth_cins = 13 THEN 'Hal'
        WHEN SS.sth_cins = 14 THEN 'Müstahsil'
        WHEN SS.sth_cins = 15 THEN 'Müstahsil Deðer Farký'
        WHEN SS.sth_cins = 16 THEN 'Kabzýmal'
        WHEN SS.sth_cins = 17 THEN 'Gider Pusulasý'
        ELSE ''
    END AS Hareket_Cinsi,

    --// NORMAL / ÝADE //--
    CASE 
        WHEN ss.sth_normal_iade = 0 THEN 'Normal'
        WHEN ss.sth_normal_iade = 1 THEN 'Ýade'
        ELSE ''
    END AS Normal_iade,

    --// EVRAK TÝPÝ //--
    CASE  
        WHEN SS.sth_evraktip = 0 THEN 'Depo Çýkýþ Fiþi'
        WHEN SS.sth_evraktip = 1 THEN 'Çýkýþ Ýrsaliyesi'
        WHEN SS.sth_evraktip = 2 THEN 'Depo Transfer Fiþi'
        WHEN SS.sth_evraktip = 3 THEN 'Giriþ Faturasý'
        WHEN SS.sth_evraktip = 4 THEN 'Çýkýþ Faturasý'
        WHEN SS.sth_evraktip = 5 THEN 'Stoklara Ýthalat Masraf Yansýtma Dekontu'
        WHEN SS.sth_evraktip = 6 THEN 'Stok Virman Fiþi'
        WHEN SS.sth_evraktip = 7 THEN 'Üretim Fiþi'
        WHEN SS.sth_evraktip = 8 THEN 'Ýlave Enflasyon Maliyet Fiþi'
        WHEN SS.sth_evraktip = 9 THEN 'Stoklara Ýlave Maliyet Yedirme Fiþi'
        WHEN SS.sth_evraktip = 10 THEN 'Antrepolardan Mal Millileþtirme Fiþi'
        WHEN SS.sth_evraktip = 11 THEN 'Antrepolar Arasý Transfer Fiþi'
        WHEN SS.sth_evraktip = 12 THEN 'Depo Giriþ Fiþi'
        WHEN SS.sth_evraktip = 13 THEN 'Giriþ Ýrsaliyesi'
        WHEN SS.sth_evraktip = 14 THEN 'Fason Giriþ Çýkýþ Fiþi'
        WHEN SS.sth_evraktip = 15 THEN 'Depolar Arasý Satýþ Fiþi'
        WHEN SS.sth_evraktip = 16 THEN 'Stok Gider Pusulasý Fiþi'
        WHEN SS.sth_evraktip = 17 THEN 'Depolar Arasý Nakliye Fiþi'
        WHEN SS.sth_evraktip = 18 THEN 'Demirbaþa Virman Dekontu'
        ELSE ''
    END AS Evrak_Tipi,

    --// FATURA / ÝRSALÝYE //--
    CASE 
        WHEN ss.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}' THEN 'Fatura'
        ELSE 'Ýrsaliye'
    END AS Fat_irs,

    ss.sth_evrakno_seri + '-' + CONVERT(varchar(max), ss.sth_evrakno_sira, 102) AS Evrak_No,
    ss.sth_belge_no AS Belge_No,

    --// MAÐAZA //--
    CASE 
        WHEN ss.sth_giris_depo_no = 105 OR ss.sth_cikis_depo_no = 105 THEN 'Ýnegöl'
        WHEN ss.sth_giris_depo_no = 10  OR ss.sth_cikis_depo_no = 10  THEN 'Gülbahçe Depo'
        ELSE 'Diðer'
    END AS Magaza,

    --// STOK //--
    ss.sth_stok_kod AS Kod,
    dbo.fn_StokIsmi(ss.sth_stok_kod) AS Stok_Adi,

    --// NET MÝKTAR //--
    CASE 
        WHEN ss.sth_cins = 9 THEN 0
        WHEN ss.sth_normal_iade = 1 THEN ss.sth_miktar * -1
        WHEN ss.sth_tip = 1 THEN ss.sth_miktar * -1
        ELSE ss.sth_miktar
    END AS Miktar,

    --// NET TUTAR //--
    CASE 
        WHEN ss.sth_cins = 9 THEN 
            (SS.Sth_tutar - 
            (ss.sth_iskonto1 + ss.sth_iskonto2 + ss.sth_iskonto3 +
             ss.sth_iskonto4 + ss.sth_iskonto5 + ss.sth_iskonto6)) * -1
        WHEN ss.sth_normal_iade = 1 THEN 
            (SS.Sth_tutar -
            (ss.sth_iskonto1 + ss.sth_iskonto2 + ss.sth_iskonto3 +
             ss.sth_iskonto4 + ss.sth_iskonto5 + ss.sth_iskonto6)) * -1
        WHEN ss.sth_tip = 1 THEN 
            (SS.Sth_tutar -
            (ss.sth_iskonto1 + ss.sth_iskonto2 + ss.sth_iskonto3 +
             ss.sth_iskonto4 + ss.sth_iskonto5 + ss.sth_iskonto6)) * -1
        ELSE 
            (SS.Sth_tutar -
            (ss.sth_iskonto1 + ss.sth_iskonto2 + ss.sth_iskonto3 +
             ss.sth_iskonto4 + ss.sth_iskonto5 + ss.sth_iskonto6))
    END AS Tutar,

    --// ORTALAMA BÝRÝM FÝYAT //--
    CASE 
        WHEN ss.sth_cins = 9 THEN 0
        ELSE ROUND(
            (SS.Sth_tutar -
            (ss.sth_iskonto1 + ss.sth_iskonto2 + ss.sth_iskonto3 +
             ss.sth_iskonto4 + ss.sth_iskonto5 + ss.sth_iskonto6))
            / NULLIF(ss.sth_miktar, 0), 2)
    END AS Ort_Birim_Fiyat,

    ROUND(SAS.sas_satis_fiyat, 2) AS SAS,

    --// FÝYAT FARKI //--
    CASE 
        WHEN ss.sth_cins = 9 THEN
            (SS.Sth_tutar -
            (ss.sth_iskonto1 + ss.sth_iskonto2 + ss.sth_iskonto3 +
             ss.sth_iskonto4 + ss.sth_iskonto5 + ss.sth_iskonto6)) * -1
        ELSE
            ROUND(
            (
                ((SS.Sth_tutar -
                (ss.sth_iskonto1 + ss.sth_iskonto2 + ss.sth_iskonto3 +
                 ss.sth_iskonto4 + ss.sth_iskonto5 + ss.sth_iskonto6))
                / NULLIF(ss.sth_miktar, 0))
                - SAS.sas_satis_fiyat
            ) * ss.sth_miktar, 2)
    END AS FARK,

    ss.sth_cari_kodu AS Cari_Kodu,
    dbo.fn_CarininIsminiBul('', ss.sth_cari_kodu) AS Cari_Adi

FROM STOK_HAREKETLERI SS WITH (NOLOCK)
OUTER APPLY (
    SELECT TOP 1 s.sas_satis_fiyat
    FROM SATINALMA_SARTLARI s
    WHERE s.sas_stok_kod = ss.sth_stok_kod
      AND s.sas_cari_kod = ss.sth_cari_kodu
      AND s.sas_basla_tarih <= ss.sth_tarih
    ORDER BY s.sas_basla_tarih DESC
) SAS

WHERE SS.sth_tarih BETWEEN @P0 AND @P1
ORDER BY ss.sth_tarih, ss.sth_evraktip;
