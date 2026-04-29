SELECT      
  hiz_sat_muh_kod AS [MUHASEBE KODU],
  hiz_isim AS [HÝZMET ADI],
  '' as [TÜR],
  cha_aciklama as [AÇIKLAMA],
  
  cha_belge_no as [BELGE NO],
  cha_karsisrmrkkodu as [SOR. MERKEZÝ],
  CONVERT(VARCHAR(MAX), cha_tarihi, 104) AS [TARÝH],
  MONTH(cha_tarihi) as [DÖNEM],
  CASE 
    WHEN cha_evrak_tip = 0 THEN ROUND(cha_aratoplam, 2) * -1 
    ELSE ROUND(cha_aratoplam, 2)
  END AS [TUTAR],
  cari_kod as [CARÝ KOD],
  cari_unvan1 AS [CARÝ ADI],
  CONVERT(VARCHAR(MAX), cha_tarihi, 104) AS [TARÝH2],
  dbo.fn_KullaniciUzunAdi(cha_lastup_user) AS [KULLANICI],
(
  SELECT top 1
COALESCE(cha_projekodu, cpr_stokbaglantikodu,HSS_projekodu)
  FROM CIRO_PRIMLERI 
 left JOIN CARI_HESAP_HAREKETLERI_EK ON
cpr_Guid = cha_ciroprim_uid
LEFT JOIN HIZMET_SATIS_SOZLESMELERI ON HSS_Guid=cha_sozlesme_uid
) AS 'PROJE',
  dbo.fn_ProjeIsmi(cha_projekodu) as [PROJE ADI],
  cha_create_date as [OLUÞTURMA TARÝHÝ]

FROM CARI_HESAP_HAREKETLERI  
JOIN CARI_HESAPLAR ON cari_kod = cha_kod
JOIN HIZMET_HESAPLARI ON cha_kasa_hizkod = hiz_kod

WHERE cha_evrak_tip IN (0, 63)
  AND cha_tip IN (0, 1)
  AND cha_cinsi = 8
  AND cha_tpoz = 0
  AND cha_ticaret_turu = 0
  AND cha_kasa_hizmet = 3
  AND cha_tarihi BETWEEN @P0 AND @P1

ORDER BY cha_create_date ASC, hiz_isim, cha_belge_no, cari_unvan1
