from __future__ import annotations

import re
import zipfile
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

import pandas as pd


@dataclass(frozen=True)
class RaporCiktisi:
    excel_yolu: Path
    zip_yolu: Path
    satir_sayisi: int
    kolon_sayisi: int

    def ozet(self) -> str:
        return (
            f"Rapor hazirlandi: {self.excel_yolu}\n"
            f"Zip dosyasi: {self.zip_yolu}\n"
            f"SatisDatasi satir/kolon: {self.satir_sayisi}/{self.kolon_sayisi}"
        )


class RaporPipeline:
    def __init__(self, cikti_klasoru: str | Path) -> None:
        self.cikti_klasoru = Path(cikti_klasoru)
        self.cikti_klasoru.mkdir(parents=True, exist_ok=True)

    def excel_ve_zip_uret(
        self,
        SatisDatasi: pd.DataFrame,
        rapor_adi: str = "SatisDatasi_Raporu",
        analiz_metni: str | None = None,
    ) -> RaporCiktisi:
        if SatisDatasi.empty:
            raise ValueError("SatisDatasi bos oldugu icin rapor uretilmedi.")

        guvenli_ad = self._dosya_adi_temizle(rapor_adi)
        zaman = datetime.now().strftime("%Y%m%d_%H%M%S")
        excel_yolu = self.cikti_klasoru / f"{guvenli_ad}_{zaman}.xlsx"
        zip_yolu = self.cikti_klasoru / f"{guvenli_ad}_{zaman}.zip"

        with pd.ExcelWriter(excel_yolu, engine="openpyxl") as writer:
            SatisDatasi.to_excel(writer, sheet_name="SatisDatasi", index=False)
            if analiz_metni:
                pd.DataFrame({"Analiz": [analiz_metni]}).to_excel(writer, sheet_name="Analiz", index=False)
            pd.DataFrame(
                {
                    "Metrik": ["Satir", "Kolon", "OlusturmaZamani"],
                    "Deger": [len(SatisDatasi), len(SatisDatasi.columns), datetime.now().isoformat(timespec="seconds")],
                }
            ).to_excel(writer, sheet_name="Ozet", index=False)

        with zipfile.ZipFile(zip_yolu, mode="w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as arsiv:
            arsiv.write(excel_yolu, arcname=excel_yolu.name)

        return RaporCiktisi(
            excel_yolu=excel_yolu,
            zip_yolu=zip_yolu,
            satir_sayisi=len(SatisDatasi),
            kolon_sayisi=len(SatisDatasi.columns),
        )

    @staticmethod
    def _dosya_adi_temizle(ad: str) -> str:
        temiz = re.sub(r"[^A-Za-z0-9_.-]+", "_", ad.strip())
        return temiz.strip("_") or "SatisDatasi_Raporu"
