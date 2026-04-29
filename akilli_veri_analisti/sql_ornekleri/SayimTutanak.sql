SELECT '--- TUTANAK ---' AS Satir

UNION ALL
SELECT 'Bu rapor aşağıdaki verileri içermektedir'

UNION ALL
SELECT ''

UNION ALL
SELECT 
    SS.sym_Stokkodu + ' | ' +
    dbo.fn_StokIsmi(ss.sym_Stokkodu) + ' | ' +
    CAST(SS.sym_miktar1 AS VARCHAR) + ' | ' +
    dbo.fn_KullaniciUzunAdi(SS.sym_create_user)
FROM SAYIM_SONUCLARI SS 
WHERE SS.sym_depono = @unit
  AND SS.sym_tarihi = @P0

UNION ALL
SELECT ''

UNION ALL
SELECT 'İmza: __________'