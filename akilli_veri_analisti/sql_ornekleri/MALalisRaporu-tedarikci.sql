DECLARE @ilktarih DATE='2026-01-01';
DECLARE @sontarih DATE='2026-12-31';
--DECLARE @depo INT ='101';


WITH SATIS AS (
SELECT sth_stok_kod,sth_tarih,sth_cikis_depo_no
FROM
dbo.STOK_HAREKETLERI
WHERE
sth_tarih >= @ilktarih 
and sth_tarih <= @sontarih
),
STOK_BILGILERI AS (
    SELECT
        S.sto_kod,
        (SELECT TOP 1 cari_unvan1 FROM dbo.CARI_HESAPLAR WHERE cari_kod = S.sto_sat_cari_kod) AS TEDARIKCI,
        (SELECT TOP 1 sta_isim FROM dbo.STOK_ALT_GRUPLARI WHERE sta_kod = S.sto_altgrup_kod) AS KATEGORI3,
        (SELECT TOP 1 ryn_ismi FROM dbo.STOK_REYONLARI WHERE ryn_kod = S.sto_reyon_kodu) AS KATEGORI1,
        (SELECT TOP 1 san_isim FROM dbo.STOK_ANA_GRUPLARI WHERE san_kod = S.sto_anagrup_kod) AS KATEGORI2
    FROM
        dbo.STOKLAR AS S
)
SELECT 
    KATEGORI1,
    KATEGORI2,
    KATEGORI3,
    TEDARIKCI, 
    STOKKOD,
    STOKAD,
	DONEM_BASI,
	ROUND(SUM(ALIS_MIKTAR), 2) AS ALIS_MIKTAR,
    ROUND(SUM(TOPLAM_ALIS_FAT), 2) AS TOPLAM_ALIS_FAT,
    ROUND(SUM(TOPLAM_IADE_FAT), 2) AS TOPLAM_IADE_FAT,
    ROUND(SUM(FIYAT_FARKI), 2) AS    FIYAT_FARKI,
    ROUND(SUM(NET_TOPLAM), 2) AS NET_TOPLAM  ,
	ROUND(SUM(KASA_SATIS_MIKTAR) ,2) AS KASA_SATIS_MIKTAR,
    ROUND(SUM(KASA_SATIS_TUTAR),2) AS KASA_SATIS_TUTAR,
	DONEM_SONU
    
FROM (
    SELECT 
        MAX(SATIS.sth_tarih) AS TARIH,
        SB.TEDARIKCI,
        SB.KATEGORI3,
        SB.KATEGORI1,
        SB.KATEGORI2,
        SATIS.sth_stok_kod AS STOKKOD,
		(dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,101,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,102,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,103,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,104,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,105,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,10,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,5,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,6,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,11,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,501,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,502,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,503,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,504,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,505,(DATEADD(day, -1, @ilktarih)))
		) as DONEM_BASI,
        dbo.fn_StokIsmi(SATIS.sth_stok_kod) as STOKAD,
		dbo.bt_AlisMiktar_Tumdepo(SATIS.sth_stok_kod, @ilktarih, @sontarih) as ALIS_MIKTAR,
        dbo.fn_bt_Alis_Fat_tarih(SATIS.sth_stok_kod, @ilktarih, @sontarih) AS TOPLAM_ALIS_FAT,
        dbo.fn_bt_Satis_Fat_tarih(SATIS.sth_stok_kod, @ilktarih, @sontarih) AS TOPLAM_IADE_FAT,
        dbo.fn_bt_Fiyat_Farki(SATIS.sth_stok_kod, @ilktarih, @sontarih) as FIYAT_FARKI,
        dbo.fn_bt_Alis_Fat_tarih(SATIS.sth_stok_kod, @ilktarih, @sontarih) - (dbo.fn_bt_Fiyat_Farki(SATIS.sth_stok_kod, @ilktarih, @sontarih)+dbo.fn_bt_Satis_Fat_tarih(SATIS.sth_stok_kod, @ilktarih, @sontarih)) AS NET_TOPLAM,
        dbo.bt_SatisMiktar_Tumdepo(SATIS.sth_stok_kod, @ilktarih, @sontarih) as KASA_SATIS_MIKTAR,
        dbo.fn_bt_Satis_F_tarih(SATIS.sth_stok_kod, @ilktarih, @sontarih) as KASA_SATIS_TUTAR,

		(((dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,101,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,102,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,103,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,104,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,105,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,5,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,6,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,10,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,11,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,501,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,502,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,503,(DATEADD(day, -1, @ilktarih)))+
		dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,504,(DATEADD(day, -1, @ilktarih)))+
        dbo.fn_DepodakiMiktar(SATIS.sth_stok_kod,505,(DATEADD(day, -1, @ilktarih)))
		)+dbo.bt_AlisMiktar_Tumdepo(SATIS.sth_stok_kod, @ilktarih, @sontarih)-
		dbo.bt_SatisMiktar_Tumdepo(SATIS.sth_stok_kod, @ilktarih, @sontarih)
		))AS DONEM_SONU

    FROM 
        SATIS
    INNER JOIN
        STOK_BILGILERI AS SB ON SATIS.sth_stok_kod = SB.sto_kod
		--WHERE SATIS.sth_cikis_depo_no=@depo
    GROUP BY 
        SATIS.sth_stok_kod, 
        SB.TEDARIKCI,
        SB.KATEGORI3,
        SB.KATEGORI1,
        SB.KATEGORI2
		--SATIS.sth_cikis_depo_no
) AS TMP
GROUP BY 
    KATEGORI1,
    KATEGORI2,
    KATEGORI3,
    TEDARIKCI,
	STOKKOD,
	STOKAD,
	DONEM_BASI,
	DONEM_SONU
ORDER BY 
    KATEGORI1,
    KATEGORI2,
    KATEGORI3,
    TEDARIKCI;
