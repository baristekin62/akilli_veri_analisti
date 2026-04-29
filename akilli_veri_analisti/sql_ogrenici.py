from __future__ import annotations

import re
from dataclasses import dataclass
from pathlib import Path

from .data_loader import sql_dosyalarini_oku

TABLO_REGEX = re.compile(
    r"(?:from|join)\s+((?:(?:\[[^\]]+\]|[A-Za-z0-9_]+)\.)?(?:\[[^\]]+\]|[A-Za-z0-9_]+))",
    re.IGNORECASE,
)
JOIN_BLOK_REGEX = re.compile(
    r"((?:inner|left|right|full|cross)?\s*join\s+.+?(?:\n\s+on\s+.+?)(?=\n\s*(?:inner|left|right|full|cross)?\s*join|\n\s*where|\n\s*group|\n\s*order|$))",
    re.IGNORECASE | re.DOTALL,
)


def sql_temizle(sql: str) -> str:
    sql = re.sub(r"/\*.*?\*/", " ", sql, flags=re.DOTALL)
    sql = re.sub(r"--.*?$", " ", sql, flags=re.MULTILINE)
    sql = re.sub(r"\n{3,}", "\n\n", sql)
    return sql.strip()


def tablo_adlarini_bul(sql: str) -> list[str]:
    bulunan = [eslesme.group(1).strip() for eslesme in TABLO_REGEX.finditer(sql)]
    temiz = []
    for tablo in bulunan:
        tablo = tablo.rstrip(";")
        if tablo not in temiz:
            temiz.append(tablo)
    return temiz


def join_bloklarini_bul(sql: str) -> list[str]:
    return [" ".join(eslesme.group(1).split()) for eslesme in JOIN_BLOK_REGEX.finditer(sql)]


@dataclass(frozen=True)
class SqlOruntusu:
    dosya: Path
    tablo_adlari: list[str]
    join_bloklari: list[str]
    sql: str

    @property
    def skor(self) -> int:
        mikro_tablo_bonus = sum(1 for tablo in self.tablo_adlari if tablo.upper() in {"[STOKLAR]", "CARI_HESAPLAR", "[CARI_HESAPLAR]"})
        return len(self.join_bloklari) * 10 + len(self.tablo_adlari) + mikro_tablo_bonus * 3

    def prompt_parcasi(self, max_karakter: int = 3000) -> str:
        tablo_ozeti = ", ".join(self.tablo_adlari) if self.tablo_adlari else "Tablo bulunamadi"
        join_ozeti = "\n".join(f"- {blok}" for blok in self.join_bloklari[:6]) or "- JOIN bulunamadi"
        kirpilmis_sql = self.sql[:max_karakter]
        return (
            f"Dosya: {self.dosya.name}\n"
            f"Tablolar: {tablo_ozeti}\n"
            f"Basarili JOIN oruntuleri:\n{join_ozeti}\n"
            f"Ornek SQL:\n{kirpilmis_sql}"
        )


class SqlOgrenici:
    def __init__(self, kritik_sql_sayisi: int = 10, max_context_chars: int = 24000) -> None:
        self.kritik_sql_sayisi = kritik_sql_sayisi
        self.max_context_chars = max_context_chars
        self.oruntuler: list[SqlOruntusu] = []

    def klasorden_ogren(self, klasor: str | Path) -> list[SqlOruntusu]:
        icerikler = sql_dosyalarini_oku(klasor)
        oruntuler: list[SqlOruntusu] = []
        for dosya, metin in icerikler.items():
            temiz_sql = sql_temizle(metin)
            oruntuler.append(
                SqlOruntusu(
                    dosya=dosya,
                    tablo_adlari=tablo_adlarini_bul(temiz_sql),
                    join_bloklari=join_bloklarini_bul(temiz_sql),
                    sql=temiz_sql,
                )
            )
        self.oruntuler = sorted(oruntuler, key=lambda oruntu: oruntu.skor, reverse=True)
        return self.oruntuler

    def sistem_promptu_uret(self, istek: str = "") -> str:
        # Eğer istek varsa, oruntuleri isteğe göre yeniden sırala
        if istek:
            istek_kelimeler = set(re.sub(r"[^\w\s]", "", istek.lower()).split())
            
            def alaka_skoru(oruntu: SqlOruntusu) -> int:
                # Dosya adı ve tablolarda eşleşen kelime sayısı
                metin = (oruntu.dosya.name + " " + " ".join(oruntu.tablo_adlari)).lower()
                metin_kelimeler = set(re.sub(r"[^\w\s]", "", metin).split())
                ortak = len(istek_kelimeler & metin_kelimeler)
                # Orijinal skor (join sayısı vb) ile hibrit bir puan oluştur
                return (ortak * 100) + oruntu.skor
                
            secilen_oruntuler = sorted(self.oruntuler, key=alaka_skoru, reverse=True)
        else:
            secilen_oruntuler = self.oruntuler
            
        secilenler = secilen_oruntuler[: self.kritik_sql_sayisi]
        parcalar: list[str] = []
        toplam = 0
        for oruntu in secilenler:
            parca = oruntu.prompt_parcasi()
            if toplam + len(parca) > self.max_context_chars:
                kalan = max(0, self.max_context_chars - toplam)
                parca = parca[:kalan]
            if parca:
                parcalar.append(parca)
                toplam += len(parca)
            if toplam >= self.max_context_chars:
                break

        if not parcalar:
            return "Henuz SQL oruntusu yok. Sorgu uretirken yalnizca Mikro ERP tablo bilgisi varsayimlarini kullan."

        return (
            "Asagidaki SQL dosyalari basarili kabul edilen Mikro ERP sorgu ornekleridir. "
            "Yeni sorgu uretirken tablo adlarini, alias kullanimini ve JOIN mantigini bunlara benzet.\n\n"
            + "\n\n---\n\n".join(parcalar)
        )
