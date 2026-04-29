let
   BaslangicTarih = Excel.CurrentWorkbook(){[Name="Baslangictarih"]}[Content]{0}[A1],
    BitisTarih = Excel.CurrentWorkbook(){[Name="BitisTarih"]}[Content]{0}[B1],
    Kaynak = Sql.Database("10.30.0.10", "MikroDB_V16_OZEN_GROSS", 
	[Query="DECLARE @baslangic as date = '20250501';
	#(lf)DECLARE @bitis as date = '20250529'
	#(lf)#(lf)
	SELECT
	#(lf)MAGNO,
	#(lf)COUNT(PFISNO) 
	#(lf)from 
	[GRFARKSERVER].[PosBack].[dbo].[SATTM010] 
	#(lf)WHERE TARIH BETWEEN CONVERT(DATE,@baslangic,104)
	AND #(lf)CONVERT(DATE,@bitis,104) 
	AND BELGETIP IN('EA','EF','2')
	#(lf)AND ISLEM=0#(lf)GROUP BY MAGNO"])
in
    Kaynak