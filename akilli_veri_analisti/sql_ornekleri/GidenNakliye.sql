select

sth_tarih AS [TARIH],
(sth_evrakno_seri +' - ' +convert(varchar(max),sth_evrakno_sira)) AS [EVRAK NO],
sth_stok_kod as [STOK KODU ],
ISNULL((SELECT sto_isim FROM STOKLAR WHERE sto_kod = sth_stok_kod),'') AS STOK_ADI,
sth_miktar AS [MIKTAR],
ISNULL((SELECT dep_adi FROM DEPOLAR WHERE dep_no = sth_cikis_depo_no),'') AS CIKIS_DEPOSU,
ISNULL((SELECT dep_adi FROM DEPOLAR WHERE dep_no = sth_nakliyedeposu),'') AS [NAKLÝYE YAPAN DEPO],
ISNULL((SELECT dep_adi FROM DEPOLAR WHERE dep_no = sth_giris_depo_no),'') AS  [GIRIS_DEPOSU],
(CASE WHEN sth_nakliyedurumu=1 
THEN 'Teslim Edildi' 
ELSE 'Yolda' END) as [NAKLÝYE DURUMU ]
from STOK_HAREKETLERI WITH(NOLOCK)
where sth_evraktip='17' 
and sth_tip = '2' 
and sth_cins='6'
AND sth_tarih >= @P0 
AND sth_tarih <= @P1 
and sth_cikis_depo_no=@unit
ORDER BY sth_tarih asc