
DECLARE @StartDate DATE = @P0;
DECLARE @EndDate DATE = @P1;

-- Tarih aralýðýndaki her ay için bir liste oluþturuyoruz
WITH DateRange AS (
    SELECT 
        DATEFROMPARTS(YEAR(@StartDate), MONTH(@StartDate), 1) AS StartOfMonth,
        EOMONTH(@StartDate) AS EndOfMonth
    UNION ALL
    SELECT 
        DATEADD(MONTH, 1, StartOfMonth),
        EOMONTH(DATEADD(MONTH, 1, StartOfMonth))
    FROM DateRange
    WHERE DATEADD(MONTH, 1, StartOfMonth) <= @EndDate
)
-- Asýl sorgu
SELECT 
ISNULL(STOK_REYONLARI.ryn_ismi,'-') AS [KATEGORÝ 1] /* KATEGORÝ 1 */ ,
ISNULL(STOK_ANA_GRUPLARI.san_isim,'-') AS [KATEGORÝ 2] /* ANA GRUP ÝSMÝ */ ,
ISNULL(STOK_ALT_GRUPLARI.sta_isim,'-') AS [KATEGORÝ 3] /* ALT GRUP ÝSMÝ */ ,
ISNULL(STOK_SEKTORLERI.sktr_ismi,'-') AS [KATEGORÝ 4] /* KATEGORÝ 4 */ ,
    sto_kod AS [STOK KOD], 
    sto_isim AS [STOK ADI],
    -- SATIÞ MÝKTAR ve TUTAR (Ocak - Aralýk)

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 1 THEN 
   
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)
	END), '') AS [OCAK SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 2 THEN 
   
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)
	END), '') AS [ÞUBAT SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 3 THEN 
    dbo.bt_SatisTutar(sto_kod, 101, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 102, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 103, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 900, StartOfMonth, EndOfMonth) END), '') AS [MART SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 4 THEN 
    dbo.bt_SatisTutar(sto_kod, 101, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 102, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 103, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth) +
    dbo.bt_SatisTutar(sto_kod, 900, StartOfMonth, EndOfMonth) END), '') AS [NÝSAN SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 5 THEN 
   
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [MAYIS SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 6 THEN 
  
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)  END), '') AS [HAZÝRAN SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 7 THEN 
  
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)  END), '') AS [TEMMUZ SATIS TUTAR],



ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 8 THEN 
    
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)  END), '') AS [AÐUSTOS SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 9 THEN 
    
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)  END), '') AS [EYLÜL SATIS TUTAR],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 10 THEN 
    
    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)  END), '') AS [EKÝM SATIS TUTAR],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 11 THEN 

    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)
END), '') AS [KASIM SATIS TUTAR],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 12 THEN 

    dbo.bt_SatisTutar(sto_kod, 104, StartOfMonth, EndOfMonth)  END), '') AS [ARALIK SATIS TUTAR]
FROM STOKLAR WITH (NOLOCK)
CROSS JOIN DateRange
LEFT OUTER JOIN STOK_ANA_GRUPLARI STOK_ANA_GRUPLARI ON
(STOK_ANA_GRUPLARI.san_kod = sto_anagrup_kod)
LEFT OUTER JOIN STOK_ALT_GRUPLARI STOK_ALT_GRUPLARI ON
(STOK_ALT_GRUPLARI.sta_kod = sto_altgrup_kod)
LEFT OUTER JOIN STOK_REYONLARI STOK_REYONLARI ON
(STOK_REYONLARI.ryn_kod = sto_reyon_kodu)
LEFT OUTER JOIN STOK_SEKTORLERI STOK_SEKTORLERI ON
(STOK_SEKTORLERI.sktr_kod = sto_sektor_kodu)

GROUP BY ryn_ismi,san_isim,sta_isim,sktr_ismi,sto_kod, sto_isim
ORDER BY sto_isim;

