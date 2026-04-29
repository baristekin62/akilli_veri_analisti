SELECT
        s.sto_kod as 'Stok Kod',
        s.sto_isim as 'Stok Adı',

        f.GenelFiyat,
        f.AtaEvler,
        f.Erikli,
        f.Kutahya,
        f.Ihsaniye,
        f.Inegol,

        ROUND(
            (
              ISNULL(f.AtaEvler,0) +
              ISNULL(f.Erikli,0) +
              ISNULL(f.Kutahya,0) +
              ISNULL(f.Ihsaniye,0) +
              ISNULL(f.Inegol,0)
            ) / 5.0, 2
        ) AS ORTALAMA_FIYAT
    FROM STOKLAR s
    CROSS APPLY (
        SELECT
            GenelFiyat = dbo.fn_StokSatisFiyati(s.sto_kod, 1,   0, 0),
            AtaEvler   = dbo.fn_StokSatisFiyati(s.sto_kod, 1, 101, 0),
            Erikli     = dbo.fn_StokSatisFiyati(s.sto_kod, 1, 102, 0),
            Kutahya    = dbo.fn_StokSatisFiyati(s.sto_kod, 1, 103, 0),
            Ihsaniye   = dbo.fn_StokSatisFiyati(s.sto_kod, 1, 104, 0),
            Inegol     = dbo.fn_StokSatisFiyati(s.sto_kod, 1, 105, 0)
    ) f
    WHERE
        s.sto_isim NOT LIKE 'M %'
        AND ABS(
            ROUND(
                (
                  ISNULL(f.AtaEvler,0) +
                  ISNULL(f.Erikli,0) +
                  ISNULL(f.Kutahya,0) +
                  ISNULL(f.Ihsaniye,0) +
                  ISNULL(f.Inegol,0)
                ) / 5.0, 2
            )
            -
            ROUND(f.GenelFiyat, 2)
        ) > 0.01; 