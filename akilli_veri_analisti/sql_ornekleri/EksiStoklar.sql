SELECT
                        COALESCE(SR.ryn_ismi, '-') AS [KATEGORÝ 1],
                        COALESCE(SAG.san_isim, '-') AS [KATEGORÝ 2],
                        COALESCE(SAGL.sta_isim, '-') AS [KATEGORÝ 3],
                        S.sto_kod AS [STOK KOD], 
                        S.sto_isim AS [STOK ADI],
                        S.sto_birim1_ad AS [BÝRÝMÝ],
                        S.sto_hammadde_kodu AS [Tedarik Tipi],
                        F.SatisFiyat AS [SATIÞ FÝYAT],
                        D.DepoMiktar AS [Maðaza Depo Miktar],
                        S.sto_sat_cari_kod AS [CARÝ KODU],
                        COALESCE(CH.cari_unvan1, '-') AS [CARÝ ÝSMÝ],
                        P.UrunSorumlusu AS [ÜR. SORUMLUSU]
                    FROM dbo.STOKLAR S WITH (NOLOCK)
                    LEFT JOIN STOK_REYONLARI SR WITH (NOLOCK) ON SR.ryn_kod = S.sto_reyon_kodu
                    LEFT JOIN STOK_ANA_GRUPLARI SAG WITH (NOLOCK) ON SAG.san_kod = S.sto_anagrup_kod
                    LEFT JOIN STOK_ALT_GRUPLARI SAGL WITH (NOLOCK) ON SAGL.sta_kod = S.sto_altgrup_kod
                    LEFT JOIN CARI_HESAPLAR CH WITH (NOLOCK) ON CH.cari_kod = S.sto_sat_cari_kod
                    CROSS APPLY (SELECT dbo.fn_StokSatisFiyati(S.sto_kod, 1, @unit, 0) AS SatisFiyat) F
                    CROSS APPLY (SELECT dbo.fn_DepodakiMiktar(S.sto_kod, @unit, GETDATE()) AS DepoMiktar) D
                    CROSS APPLY (SELECT dbo.fn_PersFullName(1, S.sto_urun_sorkod) AS UrunSorumlusu) P
                    WHERE D.DepoMiktar<0