DECLARE @ilktarih as date =@P0
DECLARE @sontarih as date=@P1


SELECT
    CONVERT(VARCHAR(MAX),sh.sth_tarih,104) AS Tarih,
    sh.sth_evraktip AS Evrak_Tip, 
    sh.sth_evrakno_seri AS Evrak_No,
     sh.sth_evrakno_sira AS Evrak_Sira,
    sh.sth_stok_kod AS Kod,
    dbo.fn_StokIsmi(sh.sth_stok_kod) AS Stok_Adi,

    SUM(CASE
        WHEN sh.sth_cins = 0 THEN
            CASE
                WHEN sh.sth_tip = 1 AND sh.sth_normal_iade IN (0, 1) THEN sh.sth_miktar * -1
                ELSE sh.sth_miktar
            END
        ELSE 0
    END) AS Miktar,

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

    CASE
        WHEN SUM(CASE
            WHEN sh.sth_cins = 0 THEN
                CASE

                    WHEN sh.sth_tip = 1 AND sh.sth_normal_iade IN (0,1) AND sh.sth_evraktip IN (1,4) THEN sh.sth_miktar * -1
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
                        WHEN sh.sth_tip = 1 AND sh.sth_normal_iade IN (0,1) AND sh.sth_evraktip IN (1,4) THEN sh.sth_miktar * -1
                        ELSE sh.sth_miktar
                    END
                ELSE 0
            END)
        ELSE 0
    END AS Ort_Net_Fiyat

FROM STOK_HAREKETLERI SH WITH (NOLOCK)

WHERE
    sh.sth_tarih BETWEEN @ilktarih AND @sontarih
    AND sh.sth_cins IN (0, 9)
    AND sh.sth_tip IN (0, 1)
    AND sh.sth_evraktip IN (1, 4, 3, 13)
    AND Sh.sth_fat_uid > '{00000000-0000-0000-0000-000000000000}'

GROUP BY
    sh.sth_tarih,
    sh.sth_evraktip,
    sh.sth_evrakno_seri,
      sh.sth_evrakno_sira,
    sh.sth_stok_kod

ORDER BY
    sh.sth_tarih ASC, 
    sh.sth_evrakno_seri ASC,
     sh.sth_evrakno_sira ASC,
    sh.sth_stok_kod ASC; 