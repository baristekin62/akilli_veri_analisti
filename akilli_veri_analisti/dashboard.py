from __future__ import annotations

from dataclasses import dataclass
from datetime import date

import pandas as pd

from .database import MikroVeritabani


@dataclass
class StratejikOncelik:
    sira: int
    baslik: str
    neden: str
    aksiyon: str

    def satir(self) -> str:
        return f"{self.sira}. {self.baslik}: {self.neden} Aksiyon: {self.aksiyon}"


class SabahOncelikDashboard:
    def __init__(self, veritabani: MikroVeritabani | None = None) -> None:
        self.veritabani = veritabani

    def uret(self, SatisDatasi: pd.DataFrame | None = None) -> list[StratejikOncelik]:
        metrikler = self._metrikleri_hesapla(SatisDatasi)
        return [
            StratejikOncelik(
                1,
                "Kritik stok kontrolu",
                f"Bugun {metrikler['kritik_stok']} kalem kritik seviyede izlenmeli.",
                "Ilk 20 stok kalemi icin siparis ve devir hizini kontrol et.",
            ),
            StratejikOncelik(
                2,
                "Tahsilat ve cari risk",
                f"Gecikmis cari sinyali {metrikler['riskli_cari']} hesap icin yuksek gorunuyor.",
                "Riskli carileri tahsilat onceligine al ve yeni sevkiyati onaydan gecir.",
            ),
            StratejikOncelik(
                3,
                "Butce sapmasi",
                f"Tahmini butce sapmasi %{metrikler['butce_sapmasi']:.1f}.",
                "Sapma yaratan gider ve iskonto kalemlerini ayni gun icinde ayristir.",
            ),
            StratejikOncelik(
                4,
                "Satis hedefi",
                f"Gunluk hedef tamamlama orani %{metrikler['hedef_orani']:.1f}.",
                "Hedef acigi varsa yuksek marjli urun ve aktif cari listesine odaklan.",
            ),
            StratejikOncelik(
                5,
                "Operasyonel odak",
                f"{date.today().isoformat()} icin veri kalitesi ve rapor tazelik kontrolu gerekli.",
                "Eksik fiyat, bos cari kodu ve negatif stok kayitlarini temizle.",
            ),
        ]

    def metin_uret(self, SatisDatasi: pd.DataFrame | None = None) -> str:
        baslik = f"Gunluk Stratejik Oncelikler - {date.today().isoformat()}"
        satirlar = [baslik, "-" * len(baslik)]
        satirlar.extend(oncelik.satir() for oncelik in self.uret(SatisDatasi))
        return "\n".join(satirlar)

    def _metrikleri_hesapla(self, SatisDatasi: pd.DataFrame | None) -> dict[str, float]:
        varsayilan = {
            "kritik_stok": 0,
            "riskli_cari": 0,
            "butce_sapmasi": 0.0,
            "hedef_orani": 0.0,
        }
        if SatisDatasi is None or SatisDatasi.empty:
            return varsayilan

        kolonlar = {str(kolon).lower(): kolon for kolon in SatisDatasi.columns}

        if "stok_miktari" in kolonlar:
            stok = pd.to_numeric(SatisDatasi[kolonlar["stok_miktari"]], errors="coerce")
            varsayilan["kritik_stok"] = int((stok <= 0).sum())

        if "gecikmis_bakiye" in kolonlar:
            bakiye = pd.to_numeric(SatisDatasi[kolonlar["gecikmis_bakiye"]], errors="coerce")
            varsayilan["riskli_cari"] = int((bakiye > 0).sum())

        if {"butce", "gerceklesen"}.issubset(kolonlar):
            butce = pd.to_numeric(SatisDatasi[kolonlar["butce"]], errors="coerce").sum()
            gerceklesen = pd.to_numeric(SatisDatasi[kolonlar["gerceklesen"]], errors="coerce").sum()
            if butce:
                varsayilan["butce_sapmasi"] = float(((gerceklesen - butce) / butce) * 100)

        if {"hedef", "satis"}.issubset(kolonlar):
            hedef = pd.to_numeric(SatisDatasi[kolonlar["hedef"]], errors="coerce").sum()
            satis = pd.to_numeric(SatisDatasi[kolonlar["satis"]], errors="coerce").sum()
            if hedef:
                varsayilan["hedef_orani"] = float((satis / hedef) * 100)

        return varsayilan
