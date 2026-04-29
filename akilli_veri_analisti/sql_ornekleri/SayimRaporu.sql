SELECT  
    sym_evrakno AS [Evrak No],  
    sym_tarihi AS [SAYIM TARIHI],  
    sym_depono AS [DEPO],  
    ISNULL((SELECT dep_adi FROM DEPOLAR WHERE dep_no = sym_depono), '') AS DEPO_ADI,  
    sym_evrakno AS [LOKASYON],  
    sym_stokkodu AS [STOK KODU],  
    ISNULL((SELECT sto_isim FROM STOKLAR WHERE sto_kod = sym_stokkodu), '') AS URUN_ADI,  
    SUM(sym_miktar1) AS [1.SAYIM MIKTARI],  
    dbo.fn_DepodakiMiktar(sym_Stokkodu, @unit, '@P0') AS 'Depo Miktarý',  
    (SUM(sym_miktar1) - dbo.fn_DepodakiMiktar(sym_Stokkodu, @unit, '@P0')) AS 'Fark'  
FROM SAYIM_SONUCLARI  
WHERE sym_tarihi = '@P0'  
AND sym_depono = @unit  
GROUP BY sym_evrakno, sym_tarihi, sym_depono, sym_stokkodu  
ORDER BY sym_evrakno ASC;
