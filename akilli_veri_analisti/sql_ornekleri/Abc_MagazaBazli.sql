
WITH SatisVerisi AS (
    SELECT
        sth_cikis_depo_no,
        sth_stok_kod,
        SUM(sth_tutar) AS ToplamCiro
    FROM 
        STOK_HAREKETLERI
    WHERE
        sth_tarih >= '20260101' AND sth_tarih <= '20260630'
        AND sth_tip = 1 
        AND sth_cins = 1
        AND sth_evraktip IN (1, 4)
    GROUP BY
        sth_cikis_depo_no, sth_stok_kod
),
DepoStoklari AS (
    SELECT
        sdp_depo_no,
        sdp_depo_kod,
        sdp_Pasif_fl
    FROM
        STOK_DEPO_DETAYLARI
    WHERE
        sdp_Pasif_fl = 0
        AND sdp_depo_no IN (101, 102, 103, 104,105) 
),
ABC_Hesaplama AS (
    SELECT
        DS.sdp_depo_no,
        S.sto_reyon_kodu,
        s.sto_anagrup_kod,
        s.sto_altgrup_kod,
        DS.sdp_depo_kod,
        sto_kod,
        sto_isim,
        ISNULL(SV.ToplamCiro, 0) AS Ciro,
        SUM(ISNULL(SV.ToplamCiro, 0)) OVER (PARTITION BY DS.sdp_depo_no, S.sto_reyon_kodu) AS DepoReyonToplamCiro,
        SUM(ISNULL(SV.ToplamCiro, 0)) OVER (PARTITION BY DS.sdp_depo_no, S.sto_reyon_kodu ORDER BY ISNULL(SV.ToplamCiro, 0) DESC) AS KümülatifCiro
    FROM
        DepoStoklari AS DS
    LEFT JOIN
        SatisVerisi AS SV ON DS.sdp_depo_no = SV.sth_cikis_depo_no AND DS.sdp_depo_kod = SV.sth_stok_kod
    INNER JOIN
        STOKLAR AS S ON DS.sdp_depo_kod = S.sto_kod
    WHERE
        dbo.fn_ReyonIsmi(S.sto_reyon_kodu) IN ('GIDA', 'GIDA DIÞI', 'NON FOOD', 'TAZE GIDA')
        and sto_isim not like 'ALISVERIS%%'
        AND sto_isim not like 'OZEN GROSS ALISVERIS%%'
        and DS.sdp_Pasif_fl=0
),
Siniflandirma AS (
    SELECT
        H.sdp_depo_no,
        H.sto_reyon_kodu,
        H.sto_anagrup_kod,
        H.sto_altgrup_kod,
        CASE
            WHEN H.Ciro = 0 THEN 'Hareketsiz'
            WHEN H.DepoReyonToplamCiro > 0 AND (H.KümülatifCiro * 100.0 / H.DepoReyonToplamCiro) <= 80.0 THEN 'A'
            WHEN H.DepoReyonToplamCiro > 0 AND (H.KümülatifCiro * 100.0 / H.DepoReyonToplamCiro) <= 95.0 THEN 'B'
            ELSE 'C'
        END AS ABC_Sýnýfý
    FROM
        ABC_Hesaplama AS H
)
SELECT
    CASE S.sdp_depo_no
        WHEN 101 THEN 'Ataevler'
        WHEN 102 THEN 'Erikli'
        WHEN 103 THEN 'Kütahya'
        WHEN 104 THEN 'Ýhsaniye'
		WHEN 105 THEN 'Ýnegöl'
        ELSE CAST(S.sdp_depo_no AS VARCHAR)
    END AS MagazaAdi,
    dbo.fn_ReyonIsmi(s.sto_reyon_kodu) as Kategori1,
    dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod) as Kategori2,
    dbo.fn_AltGrupIsmi(s.sto_anagrup_kod,s.sto_altgrup_kod) as Kategori3,
    COUNT(*) AS ToplamAktifStok,
    COUNT(CASE WHEN S.ABC_Sýnýfý = 'A' THEN 1 END) AS A_Grubu_Urun_Sayisi,
    COUNT(CASE WHEN S.ABC_Sýnýfý = 'B' THEN 1 END) AS B_Grubu_Urun_Sayisi,
    COUNT(CASE WHEN S.ABC_Sýnýfý = 'C' THEN 1 END) AS C_Grubu_Urun_Sayisi,
    COUNT(CASE WHEN S.ABC_Sýnýfý = 'Hareketsiz' THEN 1 END) AS Hareketsiz_Urun_Sayisi
FROM
    Siniflandirma AS S
GROUP BY
    S.sdp_depo_no, S.sto_reyon_kodu,s.sto_anagrup_kod,s.sto_altgrup_kod
ORDER BY
    MagazaAdi,Kategori1,Kategori2,Kategori3;