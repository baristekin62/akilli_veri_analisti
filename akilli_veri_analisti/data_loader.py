from __future__ import annotations

from concurrent.futures import ProcessPoolExecutor, as_completed
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

import numpy as np
import pandas as pd


def _excel_oku_worker(arguman: tuple[str, str | int | None]) -> tuple[str, pd.DataFrame]:
    dosya, sayfa = arguman
    tablo = pd.read_excel(dosya, sheet_name=sayfa, engine="openpyxl")
    return Path(dosya).stem, tablo


def excel_dosyalarini_paralel_oku(
    yollar: Iterable[str | Path],
    sayfa: str | int | None = 0,
    max_workers: int = 0,
) -> dict[str, pd.DataFrame]:
    dosyalar = [Path(yol) for yol in yollar]
    if not dosyalar:
        return {}

    is_sayisi = None if max_workers <= 0 else max_workers
    sonuclar: dict[str, pd.DataFrame] = {}
    with ProcessPoolExecutor(max_workers=is_sayisi) as havuz:
        gorevler = [havuz.submit(_excel_oku_worker, (str(dosya), sayfa)) for dosya in dosyalar]
        for gorev in as_completed(gorevler):
            ad, tablo = gorev.result()
            sonuclar[ad] = tablo
    return sonuclar


def sql_dosyalarini_oku(klasor: str | Path, desen: str = "*.sql") -> dict[Path, str]:
    kok = Path(klasor)
    if not kok.exists():
        return {}
    
    icerikler = {}
    for dosya in kok.rglob(desen):
        if dosya.is_file():
            baytlar = dosya.read_bytes()
            cozuldu = False
            for enc in ("utf-8-sig", "utf-16", "cp1254", "iso-8859-9", "utf-8"):
                try:
                    icerikler[dosya] = baytlar.decode(enc)
                    cozuldu = True
                    break
                except UnicodeDecodeError:
                    continue
            if not cozuldu:
                icerikler[dosya] = baytlar.decode("utf-8", errors="ignore")
    return icerikler


@dataclass
class FastEmbedIndeksi:
    model_adi: str = "BAAI/bge-small-en-v1.5"
    metinler: list[str] | None = None
    vektorler: np.ndarray | None = None

    def kur(self, metinler: list[str]) -> None:
        try:
            from fastembed import TextEmbedding
        except ImportError as hata:
            raise RuntimeError("FastEmbed kurulu degil. `pip install fastembed` komutunu calistirin.") from hata

        model = TextEmbedding(model_name=self.model_adi)
        self.metinler = metinler
        self.vektorler = np.array(list(model.embed(metinler)), dtype=np.float32)

    def ara(self, soru: str, adet: int = 5) -> list[tuple[str, float]]:
        if self.vektorler is None or self.metinler is None:
            return []

        from fastembed import TextEmbedding

        model = TextEmbedding(model_name=self.model_adi)
        soru_vektoru = np.array(next(model.embed([soru])), dtype=np.float32)
        normlar = np.linalg.norm(self.vektorler, axis=1) * np.linalg.norm(soru_vektoru)
        skorlar = np.divide(self.vektorler @ soru_vektoru, normlar, out=np.zeros(len(self.vektorler)), where=normlar != 0)
        sirali = np.argsort(skorlar)[::-1][:adet]
        return [(self.metinler[i], float(skorlar[i])) for i in sirali]
