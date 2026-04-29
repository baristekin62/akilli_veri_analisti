SELECT
    CONVERT(VARCHAR(10), ssip_tarih, 104) AS Siparis_Tarihi,
    ssip_evrakno_seri + '-' + CAST(ssip_evrakno_sira AS VARCHAR(20)) AS Evrak_No,
    ssip_satirno AS Satir_No,
    ssip_stok_kod AS Stok_Kodu,
    dbo.fn_StokIsmi(ssip_stok_kod) AS Stok_Adi,
    dbo.fn_DepoIsmi(ssip_cikdepo) AS Kaynak_Depo,
    dbo.fn_DepoIsmi(ssip_girdepo) AS Hedef_Depo,
    ssip_miktar AS Siparis_Miktari,
    ssip_teslim_miktar AS Teslim_Edilen_Miktar,
    dbo.fn_Evrak_Kalan_Miktar(ssip_miktar, ssip_teslim_miktar, ssip_kapat_fl) AS Kalan_Miktar,
    dbo.bsrfn_DepodakiMiktar(ssip_stok_kod,5,ssip_tarih) as Depo_Stok,
    ROUND(
        CASE 
            WHEN ssip_miktar = 0 THEN 0
            ELSE ssip_teslim_miktar * 100.0 / ssip_miktar
        END, 2
    ) AS Karsilama_Yuzdesi,
    ssip_teslim_tarih AS Teslimat_Tarihi,
    dbo.fn_SiparisAcikKapali(ssip_kapat_fl, ssip_miktar, ssip_teslim_miktar) AS Siparis_Durumu,
    ssip_belgeno AS Belge_No,
    CASE 
        WHEN TRY_CAST(ssip_belgeno AS INT) IS NOT NULL THEN 'Kategori Sipariþi'
        ELSE 'Maðaza Sipariþi'
    END AS Siparis_Sekli
FROM dbo.DEPOLAR_ARASI_SIPARISLER WITH (NOLOCK)
WHERE ssip_tarih >= @P0
  AND ssip_tarih <= @P1
  AND dbo.fn_StokIsmi(ssip_stok_kod) NOT LIKE 'SRF.%'
  AND dbo.fn_StokIsmi(ssip_stok_kod) NOT LIKE 'OZEN GROSS%'
ORDER BY
    ssip_tarih,
    ssip_evrakno_seri,
    ssip_evrakno_sira,
    ssip_satirno;