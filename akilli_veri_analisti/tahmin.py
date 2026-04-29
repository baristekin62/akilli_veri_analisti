from __future__ import annotations

from dataclasses import dataclass

import pandas as pd


@dataclass(frozen=True)
class TahminSonucu:
    hedef_tarih: str
    tahmin: float
    model_skoru: float

    def metin(self) -> str:
        return f"{self.hedef_tarih} icin tahmin: {self.tahmin:.2f} | model skoru: {self.model_skoru:.3f}"


class BasitStokTahminleyici:
    def tahmin_et(
        self,
        SatisDatasi: pd.DataFrame,
        tarih_kolonu: str,
        deger_kolonu: str,
        hedef_tarih: str,
    ) -> TahminSonucu:
        if tarih_kolonu not in SatisDatasi.columns or deger_kolonu not in SatisDatasi.columns:
            raise ValueError("Tahmin icin tarih ve deger kolonlari SatisDatasi icinde bulunmalidir.")

        from sklearn.linear_model import LinearRegression

        veri = SatisDatasi[[tarih_kolonu, deger_kolonu]].copy()
        veri[tarih_kolonu] = pd.to_datetime(veri[tarih_kolonu], errors="coerce")
        veri[deger_kolonu] = pd.to_numeric(veri[deger_kolonu], errors="coerce")
        veri = veri.dropna()
        if len(veri) < 3:
            raise ValueError("Tahmin icin en az 3 gecerli satir gerekir.")

        veri = veri.sort_values(tarih_kolonu)
        baslangic = veri[tarih_kolonu].min()
        x = (veri[tarih_kolonu] - baslangic).dt.days.to_numpy().reshape(-1, 1)
        y = veri[deger_kolonu].to_numpy()

        model = LinearRegression()
        model.fit(x, y)
        hedef = pd.to_datetime(hedef_tarih)
        hedef_x = [[(hedef - baslangic).days]]
        tahmin = float(model.predict(hedef_x)[0])
        skor = float(model.score(x, y))
        return TahminSonucu(hedef_tarih=hedef.date().isoformat(), tahmin=tahmin, model_skoru=skor)


def predict_sales(
    SatisDatasi: pd.DataFrame,
    tarih_kolonu: str,
    satis_kolonu: str,
    hedef_tarih: str,
) -> TahminSonucu:
    """Gecmis SatisDatasi uzerinden lineer regresyon ile satis tahmini yapar."""

    return BasitStokTahminleyici().tahmin_et(
        SatisDatasi=SatisDatasi,
        tarih_kolonu=tarih_kolonu,
        deger_kolonu=satis_kolonu,
        hedef_tarih=hedef_tarih,
    )
