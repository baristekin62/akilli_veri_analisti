SELECT sto_kod as KOD,sto_isim AS STOK_AD,
dbo.fn_DepodakiMiktar(sto_kod,12000110,getdate()-2)  as 'Gülbahçe Nakliye Depo',
dbo.fn_DepodakiMiktar(sto_kod,12000111,getdate()-2)  as 'Gülbahçe Araç Depo 34HY7469',
dbo.fn_DepodakiMiktar(sto_kod,12000112,getdate()-2)  as 'Gülbahçe Araç Depo 34RR4069',
dbo.fn_DepodakiMiktar(sto_kod,12000113,getdate()-2)  as 'Gülbahçe Araç Depo 16JAD50',
(dbo.fn_DepodakiMiktar(sto_kod,12000110,getdate()-2)+
dbo.fn_DepodakiMiktar(sto_kod,12000111,getdate()-2) +
dbo.fn_DepodakiMiktar(sto_kod,12000112,getdate()-2) +
dbo.fn_DepodakiMiktar(sto_kod,12000113,getdate()-2)) as 'Toplam Bekleyen Kabul'



FROM STOKLAR WITH (NOLOCK)


where (dbo.fn_DepodakiMiktar(sto_kod,12000110,getdate()-3)+
dbo.fn_DepodakiMiktar(sto_kod,12000111,getdate()-2) +
dbo.fn_DepodakiMiktar(sto_kod,12000112,getdate()-2) +
dbo.fn_DepodakiMiktar(sto_kod,12000113,getdate()-2) 
)<>0 
order by sto_isim