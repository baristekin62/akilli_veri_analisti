
WITH CiroAnalizi_CTE AS (
    SELECT
        s10.MAGNO,

        (
            SUM(CASE WHEN (s10.MUSNO IS NOT NULL AND s10.MUSNO <> '0' AND s10.MUSNO <> '') AND s10.BELGETIP <> '2' THEN (s10.BRUTTUT - s10.KDVTUT) ELSE 0 END) -
            SUM(CASE WHEN s10.BELGETIP = '2' AND (s10.MUSNO IS NOT NULL AND s10.MUSNO <> '0' AND s10.MUSNO <> '') THEN (s10.BRUTTUT - s10.KDVTUT) ELSE 0 END)
        ) AS KayitliMusteri_NetCiro,
        (
            SUM(CASE WHEN (s10.MUSNO IS NULL OR s10.MUSNO = '0' OR s10.MUSNO = '') AND s10.BELGETIP <> '2' THEN (s10.BRUTTUT - s10.KDVTUT) ELSE 0 END) -
            SUM(CASE WHEN s10.BELGETIP = '2' AND (s10.MUSNO IS NULL OR s10.MUSNO = '0' OR s10.MUSNO = '') THEN (s10.BRUTTUT - s10.KDVTUT) ELSE 0 END)
        ) AS NihaiTuketici_NetCiro,

        COUNT(CASE WHEN (s10.MUSNO IS NOT NULL AND s10.MUSNO <> '0' AND s10.MUSNO <> '') THEN 1 ELSE NULL END) AS KayitliMusteriFisSayisi,
        COUNT(CASE WHEN (s10.MUSNO IS NULL OR s10.MUSNO = '0' OR s10.MUSNO = '') THEN 1 ELSE NULL END) AS NihaiTuketiciFisSayisi

    FROM
        [GRFARKSERVER].[PosBack].[dbo].[SATTM010] s10 WITH(NOLOCK)
    WHERE
        s10.TARIH BETWEEN '20250601' AND '20250630'
        AND s10.MAGNO IN (101, 102, 103, 104,105)
        AND s10.BELGETIP IN ('EA', 'EF', '2')
        AND s10.ISLEM = '0' 
    GROUP BY
        s10.MAGNO
)
SELECT
    CASE cte.MAGNO
        WHEN 101 THEN 'ATAEVLER'
        WHEN 102 THEN 'ERIKLI'
        WHEN 103 THEN 'KUTAHYA'
        WHEN 104 THEN 'IHSANIYE'
		WHEN 105 THEN 'INEGOL'
        ELSE CAST(cte.MAGNO AS VARCHAR)
    END AS MAGAZA,
    cte.KayitliMusteri_NetCiro,
    cte.NihaiTuketici_NetCiro,
    (cte.KayitliMusteri_NetCiro + cte.NihaiTuketici_NetCiro) AS ToplamNetCiro,
    cte.KayitliMusteriFisSayisi,
    cte.NihaiTuketiciFisSayisi,
    (cte.KayitliMusteriFisSayisi + cte.NihaiTuketiciFisSayisi) AS ToplamFisSayisi,
    (cte.KayitliMusteri_NetCiro / NULLIF(cte.KayitliMusteriFisSayisi, 0)) AS KayitliMusteri_ATV,
    (cte.NihaiTuketici_NetCiro / NULLIF(cte.NihaiTuketiciFisSayisi, 0)) AS NihaiTuketici_ATV,
    (cte.KayitliMusteri_NetCiro / NULLIF((cte.KayitliMusteri_NetCiro + cte.NihaiTuketici_NetCiro), 0)) * 100 AS KayitliMusteri_CiroOrani_Yuzde,
    (cte.NihaiTuketici_NetCiro / NULLIF((cte.KayitliMusteri_NetCiro + cte.NihaiTuketici_NetCiro), 0)) * 100 AS NihaiTuketici_CiroOrani_Yuzde
FROM
    CiroAnalizi_CTE cte
ORDER BY
    MAGAZA;