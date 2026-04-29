;WITH STOK_HAREKET AS
(
    SELECT
        dbo.fn_ReyonIsmi(s.sto_reyon_kodu) as KATEGORI1,
        dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod) as KATEGORI2,
        dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod) as KATEGORI3,
        S.sto_kod,
        S.sto_isim,
        D.dep_adi AS Magaza,

        /* Mevcut stok */
        dbo.fn_DepodakiMiktar(s.sto_kod,dep_no,GETDATE()) AS MevcutStok,

        /* Son 30 gün satış */
        SUM(
            CASE 
                WHEN H.sth_tip = 1 
                     AND H.sth_normal_iade = 0
                     AND H.sth_tarih >= DATEADD(DAY, -30, GETDATE())
                THEN H.sth_miktar
                ELSE 0
            END
        ) AS Son30GunSatis,

        /* Son satış tarihi */
        MAX(
            CASE 
                WHEN H.sth_tip = 1 
                     AND H.sth_normal_iade = 0
                THEN H.sth_tarih
            END
        ) AS SonSatisTarihi

    FROM STOK_HAREKETLERI H
    INNER JOIN STOKLAR S 
        ON S.sto_kod = H.sth_stok_kod
    LEFT JOIN DEPOLAR D 
        ON D.dep_no = H.sth_cikis_depo_no
    LEFT JOIN STOK_DEPO_DETAYLARI SD ON sd.sdp_depo_kod=s.sto_kod

    WHERE 
        sd.sdp_Pasif_fl=0 
     AND dep_no in (101,102,103,104,105)

    GROUP BY 
        S.sto_reyon_kodu,
        S.sto_anagrup_kod,
        S.sto_altgrup_kod,
        S.sto_kod,
        S.sto_isim,
        D.dep_adi,d.dep_no
)

SELECT
    Magaza,
    KATEGORI1,
    KATEGORI2,
    KATEGORI3,
    sto_kod AS Stok_Kodu,
    sto_isim AS Urun_Adi,
    MevcutStok,
    Son30GunSatis,

    /* Günlük satış */
    CAST(
        CASE 
            WHEN Son30GunSatis > 0 
            THEN Son30GunSatis / 30.0 
            ELSE 0 
        END 
    AS DECIMAL(18,2)) AS Gunluk_Satis,

    /* Stok yeterlilik günü */
    CAST(
        CASE 
            WHEN Son30GunSatis > 0 
            THEN MevcutStok / (Son30GunSatis / 30.0)
            ELSE 999
        END
    AS DECIMAL(18,1)) AS Stok_Yeterlilik_Gunu,

    CONVERT(VARCHAR(10), SonSatisTarihi, 104) AS Son_Satis_Tarihi,

    /* Son satıştan geçen gün */
    DATEDIFF(DAY, SonSatisTarihi, GETDATE()-1) AS Son_Satisindan_Gecen_Gun,

    /* Kritik seviye */
    CASE
        WHEN MevcutStok <= 0 THEN 'Stok Yok'
        WHEN (MevcutStok / NULLIF((Son30GunSatis / 30.0),0)) <= 7 THEN 'Çok Kritik'
        WHEN (MevcutStok / NULLIF((Son30GunSatis / 30.0),0)) <= 15 THEN 'Kritik'
        WHEN (MevcutStok / NULLIF((Son30GunSatis / 30.0),0)) <= 30 THEN 'İzlenmeli'
        ELSE 'Normal'
    END AS Kritik_Seviye,

    /* Öneri */
    CASE
        WHEN MevcutStok <= 0 THEN 'ACİL SİPARİŞ'
        WHEN (MevcutStok / NULLIF((Son30GunSatis / 30.0),0)) <= 7 THEN 'ACİL SİPARİŞ'
        WHEN (MevcutStok / NULLIF((Son30GunSatis / 30.0),0)) <= 15 THEN 'Sipariş Ver'
        WHEN (MevcutStok / NULLIF((Son30GunSatis / 30.0),0)) <= 30 THEN 'Takip Et'
        ELSE 'Normal'
    END AS Onerilen_Aksiyon

FROM STOK_HAREKET
ORDER BY Magaza,KATEGORI1,KATEGORI2,KATEGORI3,
    Stok_Yeterlilik_Gunu DESC;