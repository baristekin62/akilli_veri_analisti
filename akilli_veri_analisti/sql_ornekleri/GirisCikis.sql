DECLARE @BaslangicTarihi DATE = @P0;
DECLARE @BitisTarihi DATE = @P1;

DECLARE @cols NVARCHAR(MAX) = '';
DECLARE @colsWithIsNull NVARCHAR(MAX) = '';
DECLARE @sql NVARCHAR(MAX) = '';
DECLARE @currentDate DATE = @BaslangicTarihi;

DECLARE @ToplamGirisExpr NVARCHAR(MAX) = '';
DECLARE @ToplamCikisExpr NVARCHAR(MAX) = '';
DECLARE @ToplamFireExpr  NVARCHAR(MAX) = '';

WHILE @currentDate <= @BitisTarihi
BEGIN
    DECLARE @colGiris NVARCHAR(50) = QUOTENAME(CONVERT(VARCHAR(10), @currentDate, 104) + '_GIRIS');
    DECLARE @colCikis NVARCHAR(50) = QUOTENAME(CONVERT(VARCHAR(10), @currentDate, 104) + '_CIKIS');
    DECLARE @colFire  NVARCHAR(50) = QUOTENAME(CONVERT(VARCHAR(10), @currentDate, 104) + '_FIRE');

    SET @cols += @colGiris + ', ' + @colCikis + ', ' + @colFire + ',';

    SET @colsWithIsNull += 'ISNULL(' + @colGiris + ', 0) AS ' + @colGiris + ', ';
    SET @colsWithIsNull += 'ISNULL(' + @colCikis + ', 0) AS ' + @colCikis + ', ';
    SET @colsWithIsNull += 'ISNULL(' + @colFire  + ', 0) AS ' + @colFire  + ', ';

    SET @ToplamGirisExpr += 'ISNULL(' + @colGiris + ',0) + ';
    SET @ToplamCikisExpr += 'ISNULL(' + @colCikis + ',0) + ';
    SET @ToplamFireExpr  += 'ISNULL(' + @colFire  + ',0) + ';

    SET @currentDate = DATEADD(DAY, 1, @currentDate);
END

SET @cols = LEFT(@cols, LEN(@cols) - 1);
SET @colsWithIsNull = LEFT(@colsWithIsNull, LEN(@colsWithIsNull) - 1);

SET @ToplamGirisExpr = LEFT(@ToplamGirisExpr, LEN(@ToplamGirisExpr) - 2);
SET @ToplamCikisExpr = LEFT(@ToplamCikisExpr, LEN(@ToplamCikisExpr) - 2);
SET @ToplamFireExpr  = LEFT(@ToplamFireExpr, LEN(@ToplamFireExpr) - 2);

SET @sql = '
WITH Hareketler AS
(
    SELECT
        CASE 
            WHEN h.sth_tip = 0 THEN h.sth_giris_depo_no
            WHEN h.sth_tip IN (1,2) THEN h.sth_cikis_depo_no
        END AS DEPO_NO,

        CASE 
            WHEN h.sth_tip = 0 THEN 
                CASE h.sth_giris_depo_no
                    WHEN 101 THEN ''ATAEVLER''
                    WHEN 102 THEN ''ERIKLI''
                    WHEN 103 THEN ''KUTAHYA''
                    WHEN 104 THEN ''IHSANIYE''
                    WHEN 105 THEN ''INEGOL''
                    ELSE ''DİĞER''
                END
            WHEN h.sth_tip IN (1,2) THEN 
                CASE h.sth_cikis_depo_no
                    WHEN 101 THEN ''ATAEVLER''
                    WHEN 102 THEN ''ERIKLI''
                    WHEN 103 THEN ''KUTAHYA''
                    WHEN 104 THEN ''IHSANIYE''
                    WHEN 105 THEN ''INEGOL''
                    ELSE ''DİĞER''
                END
        END AS DEPO_ADI,

        h.sth_stok_kod AS STOK_KODU,
        dbo.fn_StokIsmi(h.sth_stok_kod) AS URUN_ADI,

        CONVERT(VARCHAR(10), h.sth_tarih, 104) + ''_'' +
        CASE 
            WHEN h.sth_tip = 0 THEN ''GIRIS''
            WHEN h.sth_tip IN (1,2) AND h.sth_cins = 4 THEN ''FIRE''
            WHEN h.sth_tip IN (1,2) AND h.sth_cins IN (1,6) THEN ''CIKIS''
        END AS TarihTip,

        CAST(h.sth_miktar AS DECIMAL(18,2)) AS miktar
    FROM STOK_HAREKETLERI h WITH (NOLOCK)
    INNER JOIN STOKLAR s ON s.sto_kod = h.sth_stok_kod
    WHERE
        h.sth_tarih BETWEEN ''' + CONVERT(VARCHAR(10), @BaslangicTarihi, 120) + ''' AND ''' + CONVERT(VARCHAR(10), @BitisTarihi, 120) + '''
        AND h.sth_cins NOT IN (9, 15)
        AND CAST(s.sto_anagrup_kod AS VARCHAR) = CAST(200.30 AS VARCHAR)
        AND
        (
            (
                h.sth_tip = 0
                AND h.sth_cins IN (0,1)
                AND h.sth_evraktip IN (3,13)
                AND h.sth_giris_depo_no IN (101,102,103,104,105)
            )
            OR
            (
                h.sth_tip IN (1,2)
                AND h.sth_cins IN (1,6)
                AND h.sth_cikis_depo_no IN (101,102,103,104,105)
            )
            OR
            (
                h.sth_tip IN (1,2)
                AND h.sth_cins = 4
                AND h.sth_cikis_depo_no IN (101,102,103,104,105)
            )
        )
        AND
        (
            CASE 
                WHEN h.sth_tip = 0 THEN ''GIRIS''
                WHEN h.sth_tip IN (1,2) AND h.sth_cins = 4 THEN ''FIRE''
                WHEN h.sth_tip IN (1,2) AND h.sth_cins IN (1,6) THEN ''CIKIS''
            END
        ) IS NOT NULL
)

SELECT
    DEPO_NO,
    DEPO_ADI,
    STOK_KODU,
    URUN_ADI,
    ' + @colsWithIsNull + ',
    (' + @ToplamGirisExpr + ') AS TOPLAM_GIRIS,
    (' + @ToplamCikisExpr + ') AS TOPLAM_CIKIS,
    (' + @ToplamFireExpr  + ') AS TOPLAM_FIRE
FROM Hareketler
PIVOT
(
    SUM(miktar)
    FOR TarihTip IN (' + @cols + ')
) AS pvt
ORDER BY
    DEPO_NO, URUN_ADI;
';

EXEC sp_executesql @sql;