SELECT 
    s.sto_kod, 
    s.sto_isim, 
    d.dep_adi, 
    sh.mevcut_stok, 
    s.sto_max_stok, 
    (sh.mevcut_stok / NULLIF(s.sto_max_stok, 0)) * 100 AS bulunurluluk_orani
FROM STOKLAR s
JOIN (
    SELECT 
        sth_stok_kod, 
        sth_giris_depo_no AS depo_no, 
        SUM(CASE WHEN sth_miktar > 0 THEN sth_miktar ELSE 0 END) -
        SUM(CASE WHEN sth_miktar < 0 THEN ABS(sth_miktar) ELSE 0 END) AS mevcut_stok
    FROM STOK_HAREKETLERI
    GROUP BY sth_stok_kod, sth_giris_depo_no
) sh ON s.sto_kod = sh.sth_stok_kod
JOIN DEPOLAR d ON sh.depo_no = d.dep_no
ORDER BY d.dep_no

;