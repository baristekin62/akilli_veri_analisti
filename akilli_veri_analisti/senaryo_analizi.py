"""
senaryo_analizi.py — What-If Finansal Senaryo Simülasyon Modülü

"Dolar kuru %10 artarsa ve hammadde maliyetleri %5 yükselirse,
 Mart 2026 kârlılık hedefimiz nasıl etkilenir?" gibi soruları
 mevcut SatisDatasi verilerine göre hesaplar.
"""
from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path
from typing import Any

import pandas as pd


# ─── Veri Yapıları ────────────────────────────────────────────────────────────

@dataclass
class SenaryoParametre:
    ad: str
    deger: float          # Yüzde değişim (örn. 10.0 = %10 artış)
    aciklama: str = ""

    @property
    def carpan(self) -> float:
        return 1 + (self.deger / 100)


@dataclass
class SenaryoSonucu:
    senaryo_adi: str
    parametreler: list[SenaryoParametre]
    baz_karlilik: float
    senaryo_karlilik: float
    etkilenen_kalemler: list[dict[str, Any]] = field(default_factory=list)
    tarih: str = field(default_factory=lambda: datetime.now().strftime("%d.%m.%Y %H:%M"))

    @property
    def degisim_yuzde(self) -> float:
        if self.baz_karlilik == 0:
            return 0.0
        return round((self.senaryo_karlilik - self.baz_karlilik) / abs(self.baz_karlilik) * 100, 2)

    @property
    def etki_rengi(self) -> str:
        if self.degisim_yuzde > 0:
            return "🟢"
        elif self.degisim_yuzde < -10:
            return "🔴"
        else:
            return "🟡"

    def metin(self) -> str:
        param_ozet = ", ".join(f"{p.ad}: %{p.deger:+.1f}" for p in self.parametreler)
        return (
            f"\n{'═'*55}\n"
            f"  {self.etki_rengi} Senaryo: {self.senaryo_adi}\n"
            f"{'═'*55}\n"
            f"  Parametreler  : {param_ozet}\n"
            f"  Baz Kârlılık  : {self.baz_karlilik:,.2f} TL\n"
            f"  Yeni Kârlılık : {self.senaryo_karlilik:,.2f} TL\n"
            f"  Değişim       : %{self.degisim_yuzde:+.2f}\n"
            f"  Tarih         : {self.tarih}\n"
            f"{'═'*55}"
        )

    def dataframe(self) -> pd.DataFrame:
        """Sonucu DataFrame olarak döndür (Excel/grafik için)."""
        return pd.DataFrame([
            {
                "Parametre": p.ad,
                "Değişim (%)": p.deger,
                "Açıklama": p.aciklama,
            }
            for p in self.parametreler
        ] + [
            {"Parametre": "Baz Kârlılık (TL)", "Değişim (%)": "", "Açıklama": f"{self.baz_karlilik:,.2f}"},
            {"Parametre": "Senaryo Kârlılık (TL)", "Değişim (%)": self.degisim_yuzde, "Açıklama": f"{self.senaryo_karlilik:,.2f}"},
        ])


# ─── Ana Sınıf ────────────────────────────────────────────────────────────────

class SenaryoAnalizci:
    """
    Finansal What-If senaryo analizleri yapar.

    Kullanım::

        analizci = SenaryoAnalizci(satis_df)

        sonuc = analizci.senaryo_hesapla(
            senaryo_adi="Kötümser Senaryo",
            parametreler=[
                SenaryoParametre("Dolar Kuru", +10.0, "USD %10 artış"),
                SenaryoParametre("Hammadde", +5.0, "Maliyet artışı"),
            ]
        )
        print(sonuc.metin())
    """

    def __init__(
        self,
        satis_df: pd.DataFrame | None = None,
        gelir_kolonu: str = "satis_tutari",
        maliyet_kolonu: str = "maliyet_tutari",
        tarih_kolonu: str = "tarih",
        output_path: str | Path = "C:/Analiz_Raporlari/",
    ) -> None:
        self.satis_df = satis_df
        self.gelir_kolonu = gelir_kolonu
        self.maliyet_kolonu = maliyet_kolonu
        self.tarih_kolonu = tarih_kolonu
        self.output_path = Path(output_path)
        self.output_path.mkdir(parents=True, exist_ok=True)

    # ── Baz Hesaplama ────────────────────────────────────────────────────────

    def _baz_karlilik(self, df: pd.DataFrame | None = None) -> float:
        hedef = df if df is not None else self.satis_df
        if hedef is None or hedef.empty:
            return 0.0

        gelir = hedef[self.gelir_kolonu].sum() if self.gelir_kolonu in hedef.columns else 0.0
        maliyet = hedef[self.maliyet_kolonu].sum() if self.maliyet_kolonu in hedef.columns else 0.0
        return float(gelir - maliyet)

    # ── Genel Senaryo ────────────────────────────────────────────────────────

    def senaryo_hesapla(
        self,
        parametreler: list[SenaryoParametre],
        senaryo_adi: str = "Senaryo",
        df: pd.DataFrame | None = None,
    ) -> SenaryoSonucu:
        """
        Verilen parametrelerle kârlılık etkisini hesapla.

        Her parametre maliyet tarafını etkiler (gelir sabit).
        Kur artışı → ithalat maliyetlerini artırır.
        Hammadde artışı → direkt maliyet artışı.
        """
        hedef = df if df is not None else self.satis_df
        baz = self._baz_karlilik(hedef)

        # Maliyet üzerindeki kümülatif etki
        maliyet_carpani = 1.0
        for p in parametreler:
            if p.deger != 0:
                maliyet_carpani *= p.carpan

        if hedef is not None and not hedef.empty and self.maliyet_kolonu in hedef.columns:
            baz_maliyet = float(hedef[self.maliyet_kolonu].sum())
            baz_gelir = float(hedef[self.gelir_kolonu].sum()) if self.gelir_kolonu in hedef.columns else baz
            yeni_maliyet = baz_maliyet * maliyet_carpani
            yeni_karlilik = baz_gelir - yeni_maliyet
        else:
            # DataFrame yoksa yüzde etkiyi baz kârlılıktan hesapla
            toplam_degisim = maliyet_carpani - 1.0
            yeni_karlilik = baz * (1 - toplam_degisim)

        return SenaryoSonucu(
            senaryo_adi=senaryo_adi,
            parametreler=parametreler,
            baz_karlilik=baz,
            senaryo_karlilik=yeni_karlilik,
        )

    # ── Hazır Senaryo Şablonları ─────────────────────────────────────────────

    def dolar_etkisi_hesapla(self, kur_artis_yuzde: float, df: pd.DataFrame | None = None) -> SenaryoSonucu:
        """Dolar kuru artışının ithalat maliyetlerine etkisini hesapla."""
        return self.senaryo_hesapla(
            parametreler=[SenaryoParametre("Dolar Kuru Artışı", kur_artis_yuzde, f"USD %{kur_artis_yuzde:.1f} artış")],
            senaryo_adi=f"Kur Etkisi (+%{kur_artis_yuzde:.1f})",
            df=df,
        )

    def hammadde_etkisi_hesapla(self, artis_yuzde: float, df: pd.DataFrame | None = None) -> SenaryoSonucu:
        """Hammadde maliyet artışının kârlılığa etkisini hesapla."""
        return self.senaryo_hesapla(
            parametreler=[SenaryoParametre("Hammadde Maliyeti", artis_yuzde, f"Hammadde %{artis_yuzde:.1f} artış")],
            senaryo_adi=f"Hammadde Etkisi (+%{artis_yuzde:.1f})",
            df=df,
        )

    def karmasik_senaryo(
        self,
        kur_artis: float,
        hammadde_artis: float,
        ek_maliyet_artis: float = 0.0,
        df: pd.DataFrame | None = None,
    ) -> SenaryoSonucu:
        """Birden fazla faktörü aynı anda değerlendiren bileşik senaryo."""
        parametreler = [
            SenaryoParametre("Dolar Kuru", kur_artis, "Kur etkisi"),
            SenaryoParametre("Hammadde", hammadde_artis, "Hammadde artışı"),
        ]
        if ek_maliyet_artis:
            parametreler.append(SenaryoParametre("Ek Maliyet", ek_maliyet_artis, "Diğer maliyetler"))

        return self.senaryo_hesapla(
            parametreler=parametreler,
            senaryo_adi="Bileşik Senaryo",
            df=df,
        )

    def uc_senaryo_analizi(
        self,
        kur_artis: float,
        hammadde_artis: float,
        df: pd.DataFrame | None = None,
    ) -> list[SenaryoSonucu]:
        """İyimser / Baz / Kötümser üçlü senaryo analizi döndür."""
        return [
            self.senaryo_hesapla(
                parametreler=[
                    SenaryoParametre("Dolar Kuru", kur_artis * 0.5, "İyimser"),
                    SenaryoParametre("Hammadde", hammadde_artis * 0.5, "İyimser"),
                ],
                senaryo_adi="🟢 İyimser Senaryo",
                df=df,
            ),
            self.senaryo_hesapla(
                parametreler=[
                    SenaryoParametre("Dolar Kuru", kur_artis, "Baz"),
                    SenaryoParametre("Hammadde", hammadde_artis, "Baz"),
                ],
                senaryo_adi="🟡 Baz Senaryo",
                df=df,
            ),
            self.senaryo_hesapla(
                parametreler=[
                    SenaryoParametre("Dolar Kuru", kur_artis * 1.5, "Kötümser"),
                    SenaryoParametre("Hammadde", hammadde_artis * 1.5, "Kötümser"),
                ],
                senaryo_adi="🔴 Kötümser Senaryo",
                df=df,
            ),
        ]

    # ── Rapor ve Dışa Aktarım ────────────────────────────────────────────────

    def senaryo_raporu_olustur(
        self,
        sonuclar: list[SenaryoSonucu],
        dosya_adi: str = "SenaroyoAnalizi",
    ) -> Path:
        """Senaryo sonuçlarını Excel'e yaz ve dosya yolunu döndür."""
        zaman = datetime.now().strftime("%Y%m%d_%H%M")
        excel_yolu = self.output_path / f"{dosya_adi}_{zaman}.xlsx"

        with pd.ExcelWriter(excel_yolu, engine="openpyxl") as writer:
            ozet_satirlar = []
            for s in sonuclar:
                ozet_satirlar.append({
                    "Senaryo": s.senaryo_adi,
                    "Baz Kârlılık (TL)": round(s.baz_karlilik, 2),
                    "Senaryo Kârlılık (TL)": round(s.senaryo_karlilik, 2),
                    "Değişim (%)": s.degisim_yuzde,
                    "Tarih": s.tarih,
                })
                s.dataframe().to_excel(
                    writer,
                    sheet_name=s.senaryo_adi[:31],
                    index=False,
                )

            pd.DataFrame(ozet_satirlar).to_excel(writer, sheet_name="Özet", index=False)

        print(f"[Senaryo] Rapor oluşturuldu: {excel_yolu}")
        return excel_yolu

    def hizli_analiz(self, kur_artis: float, hammadde_artis: float, df: pd.DataFrame | None = None) -> str:
        """Hızlı konsol özeti döndür."""
        sonuclar = self.uc_senaryo_analizi(kur_artis, hammadde_artis, df)
        return "\n".join(s.metin() for s in sonuclar)
