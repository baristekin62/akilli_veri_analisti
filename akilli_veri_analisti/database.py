from __future__ import annotations

from dataclasses import dataclass
from typing import Any

import pandas as pd
from sqlalchemy import URL, create_engine, text
from sqlalchemy.engine import Engine

from .config import VeritabaniAyarlari


class GuvensizSqlHatasi(ValueError):
    """Guvenli modda calistirilmasi reddedilen SQL sorgusu."""


def sql_alchemy_url_uret(ayarlar: VeritabaniAyarlari) -> URL:
    sorgu: dict[str, str] = {"driver": ayarlar.surucu}
    if ayarlar.trusted_connection:
        sorgu["Trusted_Connection"] = "yes"
    if ayarlar.trust_server_certificate:
        sorgu["TrustServerCertificate"] = "yes"

    return URL.create(
        "mssql+pyodbc",
        username=None if ayarlar.trusted_connection else ayarlar.kullanici,
        password=None if ayarlar.trusted_connection else ayarlar.sifre,
        host=ayarlar.sunucu,
        database=ayarlar.veritabani,
        query=sorgu,
    )


def select_sorgusu_mu(sql: str) -> bool:
    temiz = sql.strip().lower()
    if not temiz:
        return False
    yasakli = (
        " insert ",
        " update ",
        " delete ",
        " drop ",
        " alter ",
        " truncate ",
        " merge ",
        " exec ",
        " execute ",
        " xp_",
        " sp_",
    )
    tek_satir = " " + " ".join(temiz.split()) + " "
    return (temiz.startswith("select") or temiz.startswith("with")) and not any(k in tek_satir for k in yasakli)


@dataclass
class MikroVeritabani:
    ayarlar: VeritabaniAyarlari
    guvenli_mod: bool = True
    _engine: Engine | None = None

    @property
    def engine(self) -> Engine:
        if self._engine is None:
            self._engine = create_engine(
                sql_alchemy_url_uret(self.ayarlar),
                pool_pre_ping=True,
                pool_recycle=1800,
                fast_executemany=True,
            )
        return self._engine

    def baglantiyi_test_et(self) -> str:
        with self.engine.connect() as baglanti:
            sonuc = baglanti.execute(text("SELECT 1 AS Durum")).scalar_one()
        return "Veritabani baglantisi basarili." if sonuc == 1 else "Veritabani baglantisi beklenmeyen sonuc verdi."

    def dataframe_oku(self, sql: str, parametreler: dict[str, Any] | None = None) -> pd.DataFrame:
        if self.guvenli_mod and not select_sorgusu_mu(sql):
            raise GuvensizSqlHatasi("Guvenli mod yalnizca SELECT/WITH sorgularina izin verir.")
        return pd.read_sql_query(text(sql), self.engine, params=parametreler)

    def select_calistir(self, sql: str, parametreler: dict[str, Any] | None = None, limit: int | None = 5000) -> pd.DataFrame:
        sorgu = sql.strip().rstrip(";")
        if limit and " top " not in f" {sorgu.lower()} " and not sorgu.lower().startswith("with"):
            sorgu = sorgu.replace("SELECT", f"SELECT TOP ({int(limit)})", 1)
            sorgu = sorgu.replace("select", f"select TOP ({int(limit)})", 1)
        return self.dataframe_oku(sorgu, parametreler)
