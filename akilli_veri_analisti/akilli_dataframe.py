from __future__ import annotations

from dataclasses import dataclass

import pandas as pd


@dataclass
class AkilliTabloAnalisti:
    pandasai_aktif: bool = True

    def sor(self, SatisDatasi: pd.DataFrame, soru: str) -> str:
        if SatisDatasi.empty:
            return "Analiz edilecek veri bulunamadi."

        if self.pandasai_aktif:
            try:
                from pandasai import SmartDataframe

                akilli_tablo = SmartDataframe(SatisDatasi)
                yanit = akilli_tablo.chat(soru)
                return str(yanit)
            except Exception as hata:  # PandasAI opsiyonel oldugu icin klasik Pandas ozetiyle devam edilir.
                return self._pandas_ozet(SatisDatasi, f"PandasAI kullanilamadi: {hata}")

        return self._pandas_ozet(SatisDatasi, "PandasAI devre disi; hizli Pandas ozeti uretildi.")

    def _pandas_ozet(self, SatisDatasi: pd.DataFrame, baslik: str) -> str:
        sayisal_kolonlar = list(SatisDatasi.select_dtypes(include="number").columns)
        satir_sayisi, kolon_sayisi = SatisDatasi.shape
        ornek_kolonlar = ", ".join(map(str, SatisDatasi.columns[:12]))
        mesaj = [
            baslik,
            f"Satir sayisi: {satir_sayisi}",
            f"Kolon sayisi: {kolon_sayisi}",
            f"Kolonlar: {ornek_kolonlar}",
        ]
        if sayisal_kolonlar:
            ozet = SatisDatasi[sayisal_kolonlar].describe().round(2).to_string()
            mesaj.append("Sayisal kolon ozeti:")
            mesaj.append(ozet)
        return "\n".join(mesaj)
