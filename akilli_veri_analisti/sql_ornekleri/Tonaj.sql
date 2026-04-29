DECLARE @depono	  AS INT= @unit	;
DECLARE @ilktarih AS DATE = @P0	   ;
DECLARE @sontarih as DATE=@P1	 ;

SELECT
CASE WHEN sto_reyon_kodu=100 then 'GIDA'
  WHEN sto_reyon_kodu=200 then ' TAZE GIDA'
  WHEN sto_reyon_kodu=300 then 'GIDA DIÞI'
  WHEN sto_reyon_kodu=400 then 'NON FOOD' ELSE '' END AS 'KATEGORI'
  ,sto_kod	  as  Kod
,sto_isim	   as Ad
,sum(sth_miktar)	as Miktar
,sto_birim4_ad	as Birim4
,Round(sto_birim4_katsayi,2)	 as  Katsayi
  ,Round(case when sto_birim4_katsayi<0 then (1/sto_birim4_katsayi)*sum(-sth_miktar) else 	(sto_birim4_katsayi)*sum(sth_miktar)	   end,2)  As Tonaj
 FROM STOK_HAREKETLERI WITH (NOLOCK)
LEFT JOIN STOKLAR WITH (NOLOCK) ON sto_kod=sth_stok_kod

where sth_tip=1 and sth_cins=1 and sth_evraktip in (1,4)	and sth_tarih between @ilktarih and @sontarih	  and sth_cikis_depo_no	is null or sth_cikis_depo_no=@depono

Group By sto_kod,sto_isim,sto_birim4_ad,sto_birim4_katsayi ,sto_reyon_kodu