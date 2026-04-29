SELECT 
        CONVERT(VARCHAR(MAX), SFD.fid_tarih, 104) AS [TARIH], 
        SFD.fid_saat AS [DEGISIM_SAATI],
		dbo.fn_DepoIsmi(sfd.fid_depo_no) AS [DEPO_ADI],
		S.sto_kod AS [STOK_KOD], 
        S.sto_isim AS [STOK_ADI], 
		SFD.fid_eskifiy_tutar AS [ESKI_FIYAT],
        SFD.fid_yenifiy_tutar AS [YENI_FIYAT]
    FROM 
        STOKLAR S WITH(NOLOCK)
    INNER JOIN 
        STOK_FIYAT_DEGISIKLIKLERI SFD 
        ON S.sto_kod = SFD.fid_stok_kod
    WHERE  
        SFD.fid_fiyat_no = 1 
        AND SFD.fid_tarih >= @P0
        AND SFD.fid_tarih <= @P1
and (sfd.fid_depo_no=@unit or sfd.fid_depo_no=0)

AND SFD.fid_eskifiy_tutar<>SFD.fid_yenifiy_tutar
    ORDER BY 
        SFD.fid_saat ASC;