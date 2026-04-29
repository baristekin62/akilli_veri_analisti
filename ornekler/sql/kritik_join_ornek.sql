SELECT
    s.sto_kod AS StokKodu,
    s.sto_isim AS StokAdi,
    c.cari_unvan1 AS CariUnvan,
    SUM(h.sth_miktar) AS ToplamMiktar
FROM [STOKLAR] AS s
INNER JOIN [STOK_HAREKETLERI] AS h
    ON h.sth_stok_kod = s.sto_kod
LEFT JOIN [CARI_HESAPLAR] AS c
    ON c.cari_kod = h.sth_cari_kodu
GROUP BY
    s.sto_kod,
    s.sto_isim,
    c.cari_unvan1;
