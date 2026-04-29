WITH SonTarih AS (
    SELECT 
        ch.cha_ciro_cari_kodu,
        ch.cha_srmrkkodu,
        c.cari_unvan1,
        --ISNULL(FORMAT(dbo.fn_CariHesapBakiye('', '', c.cari_kod, '', '', '', '', '', '', '', ''), '##,##0.00'), '') AS BAKIYE,
		c.cari_CepTel,
        ch.cha_tarihi,
		sh.sth_cikis_depo_no,
		ROUND(ch.cha_meblag , 2) AS [SON ALISVERIS TUTARI],
        ROW_NUMBER() OVER (PARTITION BY ch.cha_ciro_cari_kodu ORDER BY ch.cha_tarihi DESC) AS rn
    FROM CARI_HESAP_HAREKETLERI ch
    JOIN CARI_HESAPLAR c ON ch.cha_ciro_cari_kodu = c.cari_kod
	JOIN STOK_HAREKETLERI SH ON sh.sth_cari_kodu=ch.cha_ciro_cari_kodu
    WHERE ch.cha_ciro_cari_kodu LIKE '120%'
      AND c.cari_unvan1 NOT LIKE 'SAP CARÝLER'
      AND c.cari_unvan1 NOT LIKE 'özen%'
)
SELECT DISTINCT
    st.cha_ciro_cari_kodu AS [CARÝ KODU],
    st.cari_unvan1 AS [CARÝ ADI],
	st.cari_CepTel as [CEP NO],
    --st.BAKIYE,
    FORMAT(st.cha_tarihi, 'dd.MM.yyyy') AS [SON ALIÞVERÝÞ TARÝHÝ],
	st.[SON ALISVERIS TUTARI],
    CASE 
        WHEN st.cha_srmrkkodu = '121001' THEN 'ATAEVLER' 
        WHEN st.cha_srmrkkodu = '121002' THEN 'ERÝKLÝ'  
        WHEN st.cha_srmrkkodu = '121003' THEN 'KÜTAHYA' 
        WHEN st.cha_srmrkkodu = '121004' THEN 'ÝHSANÝYE'
		WHEN st.cha_srmrkkodu = '1200' THEN 'BURSA BÖLGE'
        ELSE '' 
    END AS [SON ALIÞVERÝÞ MAÐAZASI],
    DATEDIFF(DAY, st.cha_tarihi, GETDATE()) AS [KAÇ GÜNDÜR GELMEDÝ]
FROM SonTarih st
WHERE st.rn = 1 and sth_cikis_depo_no=@unit
ORDER BY DATEDIFF(DAY, st.cha_tarihi, GETDATE()) desc;