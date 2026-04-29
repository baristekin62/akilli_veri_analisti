WITH Kategoriler AS (
    SELECT sto_kod, sto_reyon_kodu 
    FROM STOKLAR WITH (NOLOCK)
)

SELECT 
    dbo.fn_ReyonIsmi(Kategoriler.sto_reyon_kodu) AS Kategori1,
    sh.sth_stok_kod AS Kod,
    dbo.fn_StokIsmi(sh.sth_stok_kod) AS Stok_Adi,

    -- Miktar (sadece sth_cins = 0 olanlar dahil)
    SUM(CASE 
        WHEN sh.sth_cins = 0 THEN 
            CASE 
                WHEN sh.sth_tip = 1 AND sh.sth_normal_iade  in (0, 1) THEN sh.sth_miktar * -1 
                ELSE sh.sth_miktar 
            END
        ELSE 0
    END) AS Miktar,

    -- Net Tutar: iskontolar düþülmüþ hali
    SUM(CASE 
        WHEN sh.sth_cins = 9 OR (sh.sth_tip = 1 AND sh.sth_normal_iade = 1) THEN 
            (sh.sth_tutar 
            - ISNULL(sh.sth_iskonto1, 0) 
            - ISNULL(sh.sth_iskonto2, 0) 
            - ISNULL(sh.sth_iskonto3, 0) 
            - ISNULL(sh.sth_iskonto4, 0) 
            - ISNULL(sh.sth_iskonto5, 0)) * -1 
        ELSE 
            (sh.sth_tutar 
            - ISNULL(sh.sth_iskonto1, 0) 
            - ISNULL(sh.sth_iskonto2, 0) 
            - ISNULL(sh.sth_iskonto3, 0) 
            - ISNULL(sh.sth_iskonto4, 0) 
            - ISNULL(sh.sth_iskonto5, 0))
    END) AS Net_Tutar,

    -- Ortalama Net Fiyat
    CASE 
        WHEN SUM(CASE 
            WHEN sh.sth_cins = 0 THEN 
                CASE 
                    WHEN sh.sth_tip = 1 AND sh.sth_normal_iade in  (0,1) AND sh.sth_evraktip IN (1,4) THEN sh.sth_miktar * -1 
                    ELSE sh.sth_miktar 
                END
            ELSE 0 
        END) <> 0 THEN 

            SUM(CASE 
                WHEN sh.sth_cins = 9 OR (sh.sth_tip = 1 AND sh.sth_normal_iade = 1) THEN 
                    (sh.sth_tutar 
                    - ISNULL(sh.sth_iskonto1, 0) 
                    - ISNULL(sh.sth_iskonto2, 0) 
                    - ISNULL(sh.sth_iskonto3, 0) 
                    - ISNULL(sh.sth_iskonto4, 0) 
                    - ISNULL(sh.sth_iskonto5, 0)) * -1 
                ELSE 
                    (sh.sth_tutar 
                    - ISNULL(sh.sth_iskonto1, 0) 
                    - ISNULL(sh.sth_iskonto2, 0) 
                    - ISNULL(sh.sth_iskonto3, 0) 
                    - ISNULL(sh.sth_iskonto4, 0) 
                    - ISNULL(sh.sth_iskonto5, 0))
            END) 
            / 
            SUM(CASE 
                WHEN sh.sth_cins = 0 THEN 
                    CASE 
                        WHEN sh.sth_tip = 1 AND sh.sth_normal_iade in  (0,1) AND sh.sth_evraktip IN (1,4) THEN sh.sth_miktar * -1 
                        ELSE sh.sth_miktar 
                    END
                ELSE 0 
            END)

        ELSE 0 
    END AS Ort_Net_Fiyat

FROM STOK_HAREKETLERI SH WITH (NOLOCK)
LEFT JOIN Kategoriler ON Kategoriler.sto_kod = sh.sth_stok_kod

WHERE 
    sh.sth_tarih BETWEEN @P0 AND @P1
    AND sh.sth_cins IN (0, 9)
    AND sh.sth_tip IN (0, 1)
    AND sh.sth_evraktip IN (1, 4, 3, 13)
   AND Sh.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}' 
GROUP BY 
    sh.sth_stok_kod, 
    Kategoriler.sto_reyon_kodu

ORDER BY 
    Kategoriler.sto_reyon_kodu ASC;
