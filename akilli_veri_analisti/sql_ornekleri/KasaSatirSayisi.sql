SELECT 
    SR.ryn_ismi AS [Kategori1],
    SA.san_isim AS [Kategori2],
    ST.sta_isim AS [Kategori3],
    ss.sktr_ismi AS [Kategori4],
    COUNT(*) AS [ToplamSatisSatirSayisi]
FROM 
    [GRFARKSERVER].[PosBack].[dbo].[SATTD011] S11 WITH (NOLOCK)
INNER JOIN 
[STOKLAR] S WITH (NOLOCK) ON S.sto_kod = S11.[STKKOD]
INNER JOIN 
  [STOK_REYONLARI] SR WITH (NOLOCK) ON s.sto_reyon_kodu = sr.ryn_kod
INNER JOIN 
   [STOK_ANA_GRUPLARI] SA WITH (NOLOCK) ON S.sto_anagrup_kod = SA.san_kod
INNER JOIN 
[STOK_ALT_GRUPLARI] ST WITH (NOLOCK) ON ST.sta_kod = S.sto_altgrup_kod
INNER JOIN 
[STOK_SEKTORLERI] SS WITH (NOLOCK) ON SS.sktr_kod = S.sto_sektor_kodu
WHERE 
    S11.TARIH BETWEEN @P0 AND @P1 -- Aðustos ayý tarih aralýðý
    AND S11.[MAGNO] = @unit-- Depo/Maðaza numarasý
    AND S11.ISLEMB = '0'
    AND S11.BELGETIP <> '2'
GROUP BY 
    SR.ryn_ismi,
    SA.san_isim,
    ST.sta_isim,
    ss.sktr_ismi
ORDER BY 
    [Kategori1] ASC,
    [Kategori2] ASC,
    [Kategori3] ASC,
    [Kategori4] ASC;