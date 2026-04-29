DECLARE @baslangic DATE = '2024-04-01';
DECLARE @bitis DATE = '2024-04-30';

WITH KATEGORI AS (
    SELECT ktg_kod, ktg_isim 
    FROM STOK_KATEGORILERI 
)

SELECT 
    dbo.fn_ReyonIsmi(s.sto_reyon_kodu) AS 'Reyon',
    dbo.fn_AnaGrupIsmi(s.sto_anagrup_kod) AS 'Ana Grup',
    dbo.fn_AltGrupIsmi(s.sto_anagrup_kod, s.sto_altgrup_kod) AS 'Alt Grup',
    KATEGORI.ktg_isim AS Kategori_isim,
    s.sto_kod AS 'Kod',
    s.sto_isim AS 'Stok Ýsmi',
    SUM(CAST(sth_miktar AS DECIMAL(18, 2))) AS 'Toplam Miktar' -- Miktarý sayýsal bir tipe çevirin
FROM STOK_HAREKETLERI WITH (NOLOCK)
INNER JOIN STOKLAR s ON s.sto_kod = sth_stok_kod
INNER JOIN KATEGORI ON KATEGORI.ktg_kod = s.sto_kategori_kodu  
WHERE sth_tarih >= @baslangic 
    AND sth_tarih <= @bitis 
    AND KATEGORI.ktg_kod NOT LIKE '400.40.10' 
    AND KATEGORI.ktg_kod NOT LIKE '800.10.10'
	and sth_tip=1
	and sth_cins=1
	and sth_evraktip in (1,4)
GROUP BY 
    s.sto_kod, 
    s.sto_isim, 
    KATEGORI.ktg_kod, 
    KATEGORI.ktg_isim, 
    s.sto_anagrup_kod, 
    s.sto_altgrup_kod, 
    s.sto_reyon_kodu
ORDER BY 
    KATEGORI.ktg_kod ASC, 
    KATEGORI.ktg_isim ASC;
