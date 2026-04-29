WITH SATISLAR
AS
(
       SELECT
			CONVERT(VARCHAR(MAX),A.TARIH,104) AS TARIH,
              CAST(M.DMBNO AS INT)   AS SUBE_KODU,
              M.AD                   AS SUBE_ADI ,
              CAST(A.KASIYER AS INT) KASIYER     ,
              B.ADSOYAD                          ,
              A.STKKOD                           ,
              STOKAD                             ,
              ROUND(SUM(
              CASE
              A.ISLEM
              WHEN
              '0'
              THEN
              1
              ELSE
              -1
              END * A.MIKTAR),2) SATIS_MIKTAR ,
              ROUND(SUM(
              CASE
              A.ISLEM
              WHEN
              '0'
              THEN
              1
              ELSE
              -1
              END * A.TUTAR),2) SATIS_TUTAR
       FROM
              [GRFARKSERVER].[PosBack].[dbo].[SATTD011] A WITH(NOLOCK) INNER JOIN [GRFARKSERVER].[PosBack].[dbo].[STKTM010] C WITH(NOLOCK) ON C.STKKOD=A.STKKOD INNER JOIN [GRFARKSERVER].[PosBack].[dbo].[PERTT005] B WITH(NOLOCK) ON A.KASIYER = B.PERNO INNER JOIN [GRFARKSERVER].[PosBack].[dbo].[GENTM05] M WITH(NOLOCK)ON A.MAGNO = M.DMBNO INNER JOIN [GRFARKSERVER].[PBWEB].[dbo].[TBLACIKSUBELER] SUB WITH(NOLOCK) ON SUB.SUBELER=A.MAGNO
              AND SUB.KULL_ID                                                                                                                         =1
       WHERE
              A.ISLEMB   = '0'
       AND    A.BELGETIP <> '2'
       AND    A.TARIH BETWEEN @P0 AND @P1
              AND A.MAGNO=@unit
       GROUP BY
			A.TARIH,
              M.DMBNO  ,
              M.AD     ,
              A.KASIYER,
              B.ADSOYAD,
              STOKAD   ,
              A.STKKOD )
SELECT
       *
FROM
       SATISLAR
ORDER BY
       SUBE_KODU ASC,
       KASIYER ASC  ,
       SATIS_MIKTAR DESC