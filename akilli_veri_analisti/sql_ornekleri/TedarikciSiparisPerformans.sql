SELECT 
	c.cari_kod as 'Cari Kodu',
    c.cari_unvan1 AS 'Cari Adý',
    COUNT(s.sip_evrakno_seri+'-'+convert(varchar(max),s.sip_evrakno_sira,102)) AS 'Teslim Edilen Toplam Sipariþ',
   CAST(ROUND(AVG(CAST(DATEDIFF(DAY, s.sip_teslim_tarih, sh.sth_tarih) AS DECIMAL(10, 2))), 2) AS DECIMAL(10, 2)) AS 'Ort. Teslimat Süresi',
    CAST(SUM(CASE 
                WHEN DATEDIFF(DAY, s.sip_teslim_tarih, sh.sth_tarih) <= 0 THEN 1
                ELSE 0 
            END) * 100.0 / COUNT(*) AS DECIMAL(5, 2)) AS 'Zamanýnda Teslimat Yüzdesi %',
    SUM(CASE 
            WHEN DATEDIFF(DAY, s.sip_teslim_tarih, sh.sth_tarih) > 0 THEN 1  
            ELSE 0 
        END) AS 'Geç Teslimat Sipariþ Sayýsý',
    SUM(CASE 
            WHEN DATEDIFF(DAY, s.sip_teslim_tarih, sh.sth_tarih) < 0 THEN 1 
            ELSE 0 
        END) AS 'Erken Teslim Sipariþ Sayýsý'
FROM SIPARISLER s
JOIN CARI_HESAPLAR c ON s.sip_musteri_kod = c.cari_kod
JOIN STOK_HAREKETLERI sh ON s.sip_Guid = sh.sth_sip_uid WHERE s.sip_tarih >= DATEADD(MONTH, -12, GETDATE()) 
AND s.sip_tip=1
AND S.sip_cins=0
GROUP BY c.cari_kod,c.cari_unvan1
ORDER BY c.cari_unvan1 ASC;
