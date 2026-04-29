from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

import pandas as pd


DESTEKLENEN_DOKUMAN_UZANTILARI = {".sql", ".txt", ".md", ".csv", ".xlsx", ".xls"}


@dataclass(frozen=True)
class RagAramaSonucu:
    kaynak: str
    skor: float
    metin: str

    def satir(self) -> str:
        return f"- {self.kaynak} | skor: {self.skor:.3f}\n{self.metin[:700]}"


class RagBellekIndeksi:
    def __init__(
        self,
        indeks_klasoru: str | Path,
        embedding_modeli: str = "BAAI/bge-small-en-v1.5",
        excel_satir_limiti: int = 250,
    ) -> None:
        self.indeks_klasoru = Path(indeks_klasoru)
        self.embedding_modeli = embedding_modeli
        self.excel_satir_limiti = excel_satir_limiti
        self._indeks = None

    def kur(self, dokuman_klasoru: str | Path) -> int:
        indeks, dokuman_sayisi = self._indeks_olustur(dokuman_klasoru)
        self.indeks_klasoru.mkdir(parents=True, exist_ok=True)
        indeks.storage_context.persist(persist_dir=str(self.indeks_klasoru))
        self._indeks = indeks
        return dokuman_sayisi

    def yukle(self) -> None:
        if not self.indeks_klasoru.exists():
            raise FileNotFoundError(f"RAG indeks klasoru bulunamadi: {self.indeks_klasoru}")

        self._llama_index_ayarla()
        from llama_index.core import StorageContext, load_index_from_storage

        storage_context = StorageContext.from_defaults(persist_dir=str(self.indeks_klasoru))
        self._indeks = load_index_from_storage(storage_context)

    def ara(self, soru: str, adet: int = 5) -> list[RagAramaSonucu]:
        if self._indeks is None:
            self.yukle()

        retriever = self._indeks.as_retriever(similarity_top_k=adet)
        dugumler = retriever.retrieve(soru)
        sonuclar: list[RagAramaSonucu] = []
        for dugum in dugumler:
            metadata = getattr(dugum.node, "metadata", {}) or {}
            kaynak = metadata.get("file_path") or metadata.get("file_name") or "bilinmeyen kaynak"
            sonuclar.append(
                RagAramaSonucu(
                    kaynak=str(kaynak),
                    skor=float(dugum.score or 0.0),
                    metin=dugum.node.get_content(metadata_mode="none"),
                )
            )
        return sonuclar

    def _indeks_olustur(self, dokuman_klasoru: str | Path):
        self._llama_index_ayarla()
        from llama_index.core import Document, SimpleDirectoryReader, VectorStoreIndex

        kok = Path(dokuman_klasoru)
        if not kok.exists():
            raise FileNotFoundError(f"Dokuman klasoru bulunamadi: {kok}")

        metin_dokumanlari = self._metin_dokumanlarini_yukle(kok)
        tablo_dokumanlari = self._tablo_dokumanlarini_yukle(kok, Document)
        dokumanlar = metin_dokumanlari + tablo_dokumanlari
        if not dokumanlar:
            raise ValueError(f"Indekslenecek dokuman bulunamadi: {kok}")

        indeks = VectorStoreIndex.from_documents(dokumanlar, show_progress=True)
        return indeks, len(dokumanlar)

    def _metin_dokumanlarini_yukle(self, kok: Path) -> list[object]:
        from llama_index.core import Document, SimpleDirectoryReader

        try:
            return SimpleDirectoryReader(
                input_dir=str(kok),
                recursive=True,
                required_exts=[".sql", ".txt", ".md"],
                file_metadata=lambda dosya: {"file_path": dosya, "file_name": Path(dosya).name},
            ).load_data()
        except Exception:
            dokumanlar: list[object] = []
            for dosya in self._dosyalari_bul(kok, {".sql", ".txt", ".md"}):
                metin = dosya.read_text(encoding="utf-8-sig", errors="ignore")
                dokumanlar.append(Document(text=metin, metadata={"file_path": str(dosya), "file_name": dosya.name}))
            return dokumanlar

    def _tablo_dokumanlarini_yukle(self, kok: Path, document_cls: type) -> list[object]:
        dokumanlar: list[object] = []
        for dosya in self._dosyalari_bul(kok, {".csv", ".xlsx", ".xls"}):
            try:
                if dosya.suffix.lower() == ".csv":
                    tablo = pd.read_csv(dosya, nrows=self.excel_satir_limiti)
                    metin = self._tabloyu_metinlestir(tablo, dosya.name)
                    dokumanlar.append(document_cls(text=metin, metadata={"file_path": str(dosya), "file_name": dosya.name}))
                    continue

                excel = pd.ExcelFile(dosya)
                for sayfa in excel.sheet_names:
                    tablo = pd.read_excel(excel, sheet_name=sayfa, nrows=self.excel_satir_limiti)
                    metin = self._tabloyu_metinlestir(tablo, f"{dosya.name} / {sayfa}")
                    dokumanlar.append(
                        document_cls(
                            text=metin,
                            metadata={"file_path": str(dosya), "file_name": dosya.name, "sheet_name": sayfa},
                        )
                    )
            except Exception as hata:
                metin = f"Dosya okunamadi: {dosya.name}\nHata: {hata}"
                dokumanlar.append(document_cls(text=metin, metadata={"file_path": str(dosya), "file_name": dosya.name}))
        return dokumanlar

    def _llama_index_ayarla(self) -> None:
        try:
            from llama_index.core import Settings
            from llama_index.embeddings.fastembed import FastEmbedEmbedding
        except ImportError as hata:
            raise RuntimeError(
                "LlamaIndex RAG icin `llama-index` ve `llama-index-embeddings-fastembed` paketleri kurulmalidir."
            ) from hata

        Settings.embed_model = FastEmbedEmbedding(model_name=self.embedding_modeli)
        Settings.llm = None

    @staticmethod
    def _dosyalari_bul(kok: Path, uzantilar: Iterable[str]) -> list[Path]:
        izinli = {uzanti.lower() for uzanti in uzantilar}
        return [dosya for dosya in kok.rglob("*") if dosya.is_file() and dosya.suffix.lower() in izinli]

    @staticmethod
    def _tabloyu_metinlestir(tablo: pd.DataFrame, kaynak: str) -> str:
        kolonlar = ", ".join(map(str, tablo.columns))
        ornek = tablo.head(30).to_csv(index=False)
        return (
            f"Kaynak tablo: {kaynak}\n"
            f"Satir ornegi: {len(tablo)}\n"
            f"Kolonlar: {kolonlar}\n"
            f"Ornek veri CSV:\n{ornek}"
        )
