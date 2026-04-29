from __future__ import annotations

import json
import re
import zipfile
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

import pandas as pd


@dataclass(frozen=True)
class PowerBiPaketCiktisi:
    klasor: Path
    excel_yolu: Path
    csv_yolu: Path
    parquet_yolu: Path | None
    schema_yolu: Path
    readme_yolu: Path
    zip_yolu: Path | None

    def ozet(self) -> str:
        satirlar = [
            f"Power BI uyumlu veri paketi hazirlandi: {self.klasor}",
            f"- Excel: {self.excel_yolu}",
            f"- CSV: {self.csv_yolu}",
            f"- Schema JSON: {self.schema_yolu}",
            f"- Kullanim notu: {self.readme_yolu}",
        ]
        if self.parquet_yolu:
            satirlar.append(f"- Parquet: {self.parquet_yolu}")
        if self.zip_yolu:
            satirlar.append(f"- Zip: {self.zip_yolu}")
        return "\n".join(satirlar)


class PowerBiPaketOlusturucu:
    def __init__(self, cikti_klasoru: str | Path) -> None:
        self.cikti_klasoru = Path(cikti_klasoru)
        self.cikti_klasoru.mkdir(parents=True, exist_ok=True)

    def olustur(
        self,
        SatisDatasi: pd.DataFrame,
        paket_adi: str = "SatisDatasi",
        zip_uret: bool = True,
    ) -> PowerBiPaketCiktisi:
        if SatisDatasi.empty:
            raise ValueError("SatisDatasi bos oldugu icin Power BI paketi uretilmedi.")

        guvenli_ad = self._dosya_adi_temizle(paket_adi)
        zaman = datetime.now().strftime("%Y%m%d_%H%M%S")
        paket_klasoru = self.cikti_klasoru / f"{guvenli_ad}_{zaman}"
        paket_klasoru.mkdir(parents=True, exist_ok=True)

        SatisDatasi = self._kolonlari_temizle(SatisDatasi)
        excel_yolu = paket_klasoru / "SatisDatasi.xlsx"
        csv_yolu = paket_klasoru / "SatisDatasi.csv"
        parquet_yolu = paket_klasoru / "SatisDatasi.parquet"
        schema_yolu = paket_klasoru / "SatisDatasi_schema.json"
        readme_yolu = paket_klasoru / "README_PowerBI.txt"

        with pd.ExcelWriter(excel_yolu, engine="openpyxl") as writer:
            SatisDatasi.to_excel(writer, sheet_name="SatisDatasi", index=False)
            pd.DataFrame(self._schema_uret(SatisDatasi)).to_excel(writer, sheet_name="Schema", index=False)

        SatisDatasi.to_csv(csv_yolu, index=False, encoding="utf-8-sig")

        yazilan_parquet: Path | None = None
        try:
            SatisDatasi.to_parquet(parquet_yolu, index=False)
            yazilan_parquet = parquet_yolu
        except Exception:
            yazilan_parquet = None

        schema_yolu.write_text(
            json.dumps(
                {
                    "table": "SatisDatasi",
                    "created_at": datetime.now().isoformat(timespec="seconds"),
                    "row_count": int(len(SatisDatasi)),
                    "column_count": int(len(SatisDatasi.columns)),
                    "columns": self._schema_uret(SatisDatasi),
                },
                ensure_ascii=False,
                indent=2,
            ),
            encoding="utf-8",
        )

        readme_yolu.write_text(self._readme_metni(yazilan_parquet is not None), encoding="utf-8")

        zip_yolu: Path | None = None
        if zip_uret:
            zip_yolu = self.cikti_klasoru / f"{guvenli_ad}_{zaman}.zip"
            with zipfile.ZipFile(zip_yolu, mode="w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as arsiv:
                for dosya in paket_klasoru.iterdir():
                    arsiv.write(dosya, arcname=f"{paket_klasoru.name}/{dosya.name}")

        return PowerBiPaketCiktisi(
            klasor=paket_klasoru,
            excel_yolu=excel_yolu,
            csv_yolu=csv_yolu,
            parquet_yolu=yazilan_parquet,
            schema_yolu=schema_yolu,
            readme_yolu=readme_yolu,
            zip_yolu=zip_yolu,
        )

    @staticmethod
    def _schema_uret(SatisDatasi: pd.DataFrame) -> list[dict[str, object]]:
        schema: list[dict[str, object]] = []
        for kolon in SatisDatasi.columns:
            seri = SatisDatasi[kolon]
            schema.append(
                {
                    "name": str(kolon),
                    "dtype": str(seri.dtype),
                    "null_count": int(seri.isna().sum()),
                    "unique_count": int(seri.nunique(dropna=True)),
                    "sample": None if seri.dropna().empty else str(seri.dropna().iloc[0])[:120],
                }
            )
        return schema

    @staticmethod
    def _kolonlari_temizle(SatisDatasi: pd.DataFrame) -> pd.DataFrame:
        temiz = SatisDatasi.copy()
        yeni_kolonlar: list[str] = []
        gorulen: dict[str, int] = {}
        for kolon in temiz.columns:
            ad = re.sub(r"\s+", "_", str(kolon).strip())
            ad = re.sub(r"[^\w.-]", "_", ad, flags=re.UNICODE).strip("_") or "Kolon"
            adet = gorulen.get(ad, 0)
            gorulen[ad] = adet + 1
            yeni_kolonlar.append(ad if adet == 0 else f"{ad}_{adet + 1}")
        temiz.columns = yeni_kolonlar
        return temiz

    @staticmethod
    def _dosya_adi_temizle(ad: str) -> str:
        temiz = re.sub(r"[^A-Za-z0-9_.-]+", "_", ad.strip())
        return temiz.strip("_") or "SatisDatasi"

    @staticmethod
    def _readme_metni(parquet_var: bool) -> str:
        kaynaklar = ["SatisDatasi.xlsx", "SatisDatasi.csv"]
        if parquet_var:
            kaynaklar.append("SatisDatasi.parquet")
        return (
            "Power BI / BI Araci Veri Paketi\n"
            "================================\n\n"
            "Tablo adi: SatisDatasi\n"
            f"Kaynak dosyalar: {', '.join(kaynaklar)}\n\n"
            "Power BI icin onerilen kullanim:\n"
            "1. Get Data > Text/CSV ile SatisDatasi.csv dosyasini secin.\n"
            "2. Daha buyuk veri setlerinde Parquet dosyasini tercih edin.\n"
            "3. Kolon tipleri icin SatisDatasi_schema.json veya Excel icindeki Schema sayfasini kontrol edin.\n"
            "4. Rapor modelinde tablo adini SatisDatasi olarak birakin.\n"
        )
