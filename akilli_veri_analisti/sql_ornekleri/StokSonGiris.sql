 SELECT TOP 100 PERCENT 
        CONVERT(VARCHAR(MAX), h.sth_tarih, 104) AS [Tarih],
        s.sto_kod AS [Kodu],
        s.sto_isim AS [Ýsmi],
		dbo.fn_CarininIsminiBul('',s.sto_sat_cari_kod) as 'Cari Adi',
        ROUND(h.sth_miktar, 2) AS [Son Giriþ Miktar],
        s.sto_birim1_ad AS [Birim],
        ROUND(ISNULL(STH_NET_DEGER_ANA / sth_miktar, 0.0), 2) AS [Son Giriþ Birim Fiyatý],
        ROUND(ISNULL(STH_NET_DEGER_ANA, 0.0), 2) AS [Son Giriþ Tutarý Ana],
        CASE 
            WHEN h.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}' THEN 'Fatura'
            ELSE 'Ýrsaliye'
        END AS [Evrak Durum],
        dbo.fn_DepoIsmi(h.sth_giris_depo_no) AS [Depo]
    FROM 
    (
        SELECT 
            sth_stok_kod,
            sth_Guid,
            ROW_NUMBER() OVER (PARTITION BY sth_stok_kod ORDER BY sth_tarih DESC, sth_create_date DESC) AS rn
        FROM STOK_HAREKETLERI WITH (NOLOCK)
        WHERE sth_evraktip IN (3, 13) 
          AND sth_cins NOT IN (9, 15) 
          AND sth_normal_iade = 0
    ) C
    INNER JOIN STOKLAR s ON s.sto_kod = C.sth_stok_kod
    INNER JOIN STOK_HAREKETLERI_VIEW_WITH_INDEX_02 h ON h.sth_Guid = C.sth_Guid
    INNER JOIN DEPOLAR ON dep_no = h.sth_giris_depo_no
    WHERE rn = 1 AND CONVERT(date, H.sth_tarih) BETWEEN CONVERT(date, @P0) AND CONVERT(date, @P1)
    ORDER BY h.sth_tarih, C.sth_stok_kod, dep_adi;