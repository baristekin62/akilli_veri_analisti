from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from .asistan import VeriAnalistiAsistani


@dataclass(frozen=True)
class IsAdimi:
    sira: int
    ad: str
    aciklama: str

    def satir(self) -> str:
        return f"{self.sira}. {self.ad}: {self.aciklama}"


@dataclass
class IsPlani:
    baslik: str
    adimlar: list[IsAdimi]

    def metin(self) -> str:
        satirlar = [self.baslik, "-" * len(self.baslik)]
        satirlar.extend(adim.satir() for adim in self.adimlar)
        return "\n".join(satirlar)


@dataclass
class IsAkisiSonucu:
    plan: IsPlani
    mesajlar: list[str] = field(default_factory=list)

    def metin(self) -> str:
        return "\n\n".join([self.plan.metin(), *self.mesajlar])


class OtonomIsAkisi:
    def __init__(self, asistan: "VeriAnalistiAsistani") -> None:
        self.asistan = asistan

    def plan_olustur(self, istek: str, dashboard: bool = False) -> IsPlani:
        adimlar = [
            IsAdimi(1, "Baglam ve schema kontrolu", "Basarili SQL orneklerinden Mikro ERP tablo iliskileri okunacak."),
            IsAdimi(2, "SQL uretimi", "Dogal dildeki istek guvenli SELECT sorgusuna cevrilecek."),
            IsAdimi(3, "Sorgu calistirma", "Sonuc verisi SatisDatasi adli Pandas DataFrame'ine aktarilacak."),
            IsAdimi(4, "Excel ve Zip", "SatisDatasi Excel raporuna yazilip zip arsivine sikistirilacak."),
        ]
        if dashboard or "dashboard" in istek.lower():
            adimlar.append(IsAdimi(5, "Dashboard", "Plotly HTML ve Streamlit yerel web arayuzu hazirlanacak."))
            adimlar.append(IsAdimi(6, "Bildirim", "Uretilen dosya yollari ve calistirma komutu bildirilecek."))
        else:
            adimlar.append(IsAdimi(5, "Bildirim", "Uretilen dosya yollari bildirilecek."))
        return IsPlani("Is Plani", adimlar)

    def calistir(
        self,
        istek: str,
        sql_klasoru: str | Path | None,
        cikti_klasoru: str | Path,
        dashboard: bool = False,
        limit: int = 5000,
    ) -> IsAkisiSonucu:
        plan = self.plan_olustur(istek, dashboard=dashboard)
        mesajlar: list[str] = []

        if sql_klasoru:
            mesajlar.append(self.asistan.sql_klasorunden_ogren(sql_klasoru))

        analiz = self.asistan.sorgula_ve_analiz_et(istek, limit=limit)
        mesajlar.append(analiz)

        rapor = self.asistan.rapor_excel_zip_uret(
            tablo_adi="SatisDatasi",
            cikti_klasoru=cikti_klasoru,
            rapor_adi="SatisDatasi_Raporu",
            analiz_metni=analiz,
        )
        mesajlar.append(rapor.ozet())

        if dashboard or "dashboard" in istek.lower():
            dashboard_ciktisi = self.asistan.dashboard_web_hazirla(
                tablo_adi="SatisDatasi",
                cikti_klasoru=cikti_klasoru,
                baslik="SatisDatasi Dashboard",
            )
            mesajlar.append(dashboard_ciktisi.ozet())

        mesajlar.append("Bildirim: Is akisi tamamlandi.")
        return IsAkisiSonucu(plan=plan, mesajlar=mesajlar)
