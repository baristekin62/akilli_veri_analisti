
DECLARE @StartDate DATE = @P0;
DECLARE @EndDate DATE = @P1;

-- Tarih araliiindaki her ay iiin bir liste oluşturuyoruz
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
-- Asil sorgu
SELECT 
ISNULL(STOK_REYONLARI.ryn_ismi,'-') AS [KATEGORi 1] /* KATEGORi 1 */ ,
ISNULL(STOK_ANA_GRUPLARI.san_isim,'-') AS [KATEGORi 2] /* ANA GRUP iSMi */ ,
ISNULL(STOK_ALT_GRUPLARI.sta_isim,'-') AS [KATEGORi 3] /* ALT GRUP iSMi */ ,
ISNULL(STOK_SEKTORLERI.sktr_ismi,'-') AS [KATEGORi 4] /* KATEGORi 4 */ ,
	sto_yabanci_isim as [SAP],
    sto_kod AS [STOK KOD], 
    sto_isim AS [STOK ADI],

    -- SATIi MiKTAR ve TUTAR (Ocak - Aralik)
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 1 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER OCAK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 1 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi OCAK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 1 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA OCAK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 1 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE OCAK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 1 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL OCAK],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 2 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER ŞUBAT],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 2 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi ŞUBAT],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 2 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA ŞUBAT],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 2 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE ŞUBAT],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 2 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL ŞUBAT],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 3 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER MART],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 3 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi MART],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 3 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA MART],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 3 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE MART],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 3 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL MART],


ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 4 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER NiSAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 4 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi NiSAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 4 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA NiSAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 4 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE NiSAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 4 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL NİSAN],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 5 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER MAYIS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 5 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi MAYIS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 5 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA MAYIS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 5 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE MAYIS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 5 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL MAYIS],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 6 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER HAZiRAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 6 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi HAZiRAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 6 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA HAZiRAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 6 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE HAZiRAN],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 6 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL HAZİRAN],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 7 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER TEMMUZ],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 7 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi TEMMUZ],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 7 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA TEMMUZ],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 7 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE TEMMUZ],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 7 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL TEMMUZ],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 8 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER AĞUSTOS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 8 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi AĞUSTOS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 8 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA AĞUSTOS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 8 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE AĞUSTOS],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 8 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL AĞUSTOS],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 9 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER EYLüL],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 9 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi EYLüL],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 9 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA EYLüL],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 9 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE EYLüL],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 9 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL EYLÜL],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 10 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER EKiM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 10 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi EKiM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 10 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA EKiM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 10 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE EKiM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 10 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL EKİM],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 11 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER KASIM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 11 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi KASIM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 11 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA KASIM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 11 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE KASIM],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 11 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL KASIM],

ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 12 THEN dbo.bt_SatisMiktar(sto_kod, 101, StartOfMonth, EndOfMonth) END), '') AS [ATAEVLER ARALIK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 12 THEN dbo.bt_SatisMiktar(sto_kod, 102, StartOfMonth, EndOfMonth) END), '') AS [ERiKLi ARALIK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 12 THEN dbo.bt_SatisMiktar(sto_kod, 103, StartOfMonth, EndOfMonth) END), '') AS [KüTAHYA ARALIK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 12 THEN dbo.bt_SatisMiktar(sto_kod, 104, StartOfMonth, EndOfMonth) END), '') AS [iHSANiYE ARALIK],
ISNULL(MAX(CASE WHEN DATEPART(MONTH, StartOfMonth) = 12 THEN dbo.bt_SatisMiktar(sto_kod, 105, StartOfMonth, EndOfMonth) END), '') AS [iNEGOL ARALIK]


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
where ISNULL(STOK_ALT_GRUPLARI.sta_isim,'-')='KIRMIZI ET'
GROUP BY ryn_ismi,san_isim,sta_isim,sktr_ismi,sto_kod, sto_isim,sto_yabanci_isim
ORDER BY sto_isim;

