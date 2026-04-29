DECLARE @ilktarih AS DATE =@P0
DECLARE @sontarih AS DATE =@P1






    SELECT
        dbo.fn_ReyonIsmi(sto_reyon_kodu) AS Kategori1,
        dbo.fn_AnagrupIsmi(sto_anagrup_kod) AS Kategori2,
        dbo.fn_AltGrupIsmi(sto_anagrup_kod, sto_altgrup_kod) AS Kategori3,
        COUNT(sto_kod) AS Urun_Sayisi,
        SUM(
dbo.bt_SatisTutar(sto_kod,101,@ilktarih,@sontarih) +
dbo.bt_SatisTutar(sto_kod,102,@ilktarih,@sontarih) +
dbo.bt_SatisTutar(sto_kod,103,@ilktarih,@sontarih) +
dbo.bt_SatisTutar(sto_kod,104,@ilktarih,@sontarih) +
dbo.bt_SatisTutar(sto_kod,105,@ilktarih,@sontarih)) AS Tutar 
    FROM
        STOKLAR
    WHERE
        sto_sezon_kodu = 'HORECA'
    GROUP BY
        sto_reyon_kodu,
        sto_anagrup_kod,
        sto_altgrup_kod
ORDER BY
    sto_reyon_kodu,
        sto_anagrup_kod,
        sto_altgrup_kod