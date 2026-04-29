from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv


def _env_bool(ad: str, varsayilan: bool) -> bool:
    deger = os.getenv(ad)
    if deger is None:
        return varsayilan
    return deger.strip().lower() in {"1", "true", "yes", "evet", "on"}


def _env_int(ad: str, varsayilan: int) -> int:
    deger = os.getenv(ad)
    if deger is None or deger.strip() == "":
        return varsayilan
    return int(deger)


@dataclass(frozen=True)
class VeritabaniAyarlari:
    surucu: str
    sunucu: str
    veritabani: str
    kullanici: str | None = None
    sifre: str | None = None
    trusted_connection: bool = True
    trust_server_certificate: bool = True

    @classmethod
    def ortamdan_oku(cls) -> "VeritabaniAyarlari":
        return cls(
            surucu=os.getenv("MIKRO_SQL_DRIVER", "ODBC Driver 18 for SQL Server"),
            sunucu=os.getenv("MIKRO_SQL_SERVER", "localhost"),
            veritabani=os.getenv("MIKRO_SQL_DATABASE", "MIKRO_DB"),
            kullanici=os.getenv("MIKRO_SQL_USER") or None,
            sifre=os.getenv("MIKRO_SQL_PASSWORD") or None,
            trusted_connection=_env_bool("MIKRO_SQL_TRUSTED_CONNECTION", True),
            trust_server_certificate=_env_bool("MIKRO_SQL_TRUST_SERVER_CERTIFICATE", True),
        )


@dataclass(frozen=True)
class ModelAyarlari:
    model_yolu: Path
    context_window: int = 4096
    n_gpu_layers: int = -1
    n_threads: int = 0
    temperature: float = 0.1
    max_tokens: int = 1024

    @classmethod
    def ortamdan_oku(cls) -> "ModelAyarlari":
        return cls(
            model_yolu=Path(os.getenv("LLAMA_MODEL_PATH", "model.gguf")),
            context_window=_env_int("LLAMA_CONTEXT_WINDOW", 4096),
            n_gpu_layers=_env_int("LLAMA_GPU_LAYERS", -1),
            n_threads=_env_int("LLAMA_THREADS", 0),
        )


@dataclass(frozen=True)
class PerformansAyarlari:
    kritik_sql_sayisi: int = 10
    max_sql_context_chars: int = 24000
    excel_max_workers: int = 0
    pandasai_aktif: bool = True
    guvenli_sql_modu: bool = True
    fastembed_modeli: str = "BAAI/bge-small-en-v1.5"

    @classmethod
    def ortamdan_oku(cls) -> "PerformansAyarlari":
        return cls(
            kritik_sql_sayisi=_env_int("KRITIK_SQL_SAYISI", 10),
            max_sql_context_chars=_env_int("MAX_SQL_CONTEXT_CHARS", 24000),
            excel_max_workers=_env_int("EXCEL_MAX_WORKERS", 0),
            pandasai_aktif=_env_bool("PANDASAI_AKTIF", True),
            guvenli_sql_modu=_env_bool("GUVENLI_SQL_MODU", True),
            fastembed_modeli=os.getenv("FASTEMBED_MODEL", "BAAI/bge-small-en-v1.5"),
        )


@dataclass(frozen=True)
class DosyaAyarlari:
    dokuman_klasoru: Path = Path("dokumanlar")
    rag_indeks_klasoru: Path = Path(".rag_index")
    cikti_klasoru: Path = Path("ciktilar")
    streamlit_port: int = 8501

    @classmethod
    def ortamdan_oku(cls) -> "DosyaAyarlari":
        return cls(
            dokuman_klasoru=Path(os.getenv("DOKUMAN_KLASORU", "dokumanlar")),
            rag_indeks_klasoru=Path(os.getenv("RAG_INDEKS_KLASORU", ".rag_index")),
            cikti_klasoru=Path(os.getenv("CIKTI_KLASORU", "ciktilar")),
            streamlit_port=_env_int("STREAMLIT_PORT", 8501),
        )


@dataclass(frozen=True)
class UygulamaAyarlari:
    veritabani: VeritabaniAyarlari
    model: ModelAyarlari
    performans: PerformansAyarlari
    dosya: DosyaAyarlari

    @classmethod
    def ortamdan_oku(cls, env_yolu: str | Path | None = ".env") -> "UygulamaAyarlari":
        if env_yolu:
            load_dotenv(env_yolu)
        else:
            load_dotenv()

        return cls(
            veritabani=VeritabaniAyarlari.ortamdan_oku(),
            model=ModelAyarlari.ortamdan_oku(),
            performans=PerformansAyarlari.ortamdan_oku(),
            dosya=DosyaAyarlari.ortamdan_oku(),
        )
