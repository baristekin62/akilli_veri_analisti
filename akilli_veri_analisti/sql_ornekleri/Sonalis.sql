WITH SonAlis AS (
    SELECT 
        sth_stok_kod, 
        sth_giris_depo_no, 
        CONVERT(VARCHAR(10), MAX(sth_tarih), 104) AS SonAlisTarihi,
        MAX(sth_miktar) AS Miktar,
        dbo.fn_DepodakiMiktar(sth_stok_kod, sth_giris_depo_no, GETDATE()) AS DepoMiktar
    FROM STOK_HAREKETLERI 
    WHERE sth_fat_uid > '{00000000-0000-0000-0000-000000000000}'
        AND sth_tip = 0 
        AND sth_cins = 0 
        AND sth_evraktip IN (3, 13)	
    GROUP BY sth_stok_kod, sth_giris_depo_no
)

SELECT 
    SA.sth_stok_kod AS 'Kod',
    dbo.fn_StokIsmi(SA.sth_stok_kod) AS 'Stok Ýsmi',
    dbo.fn_DepoIsmi(SA.sth_giris_depo_no) AS 'Giriþ Depo',
    SA.SonAlisTarihi AS 'Son Alýþ Tarihi',
    SA.DepoMiktar AS 'Depo Miktarý'
FROM SonAlis SA
ORDER BY SA.SonAlisTarihi DESC;
