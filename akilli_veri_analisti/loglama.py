"""
loglama.py — Akıllı Hata Hafızası ve SQL Pattern Öğrenme Sistemi

Sistem kullandıkça hangi SQL'in çalıştığını ve hangi hatanın nasıl düzeltildiğini
JSONL formatında kaydeder. Bir sonraki sorguda bu hafızadan context sunar.
"""
from __future__ import annotations

import json
import logging
import os
import re
from datetime import datetime
from pathlib import Path
from typing import Any


# ─── Sabitler ────────────────────────────────────────────────────────────────

_VARSAYILAN_LOG_KLASORU = Path(os.getenv("LOG_KLASORU", "C:/Analiz_Raporlari/logs"))
_LOG_SEVIYESI = os.getenv("LOG_SEVIYESI", "INFO").upper()
_MAX_PATTERN_SAYISI = 50  # Hafızada tutulacak maksimum başarılı SQL sayısı


# ─── Yardımcı ─────────────────────────────────────────────────────────────────

def _simdi() -> str:
    return datetime.now().strftime("%Y-%m-%d %H:%M:%S")


def _jsonl_ekle(yol: Path, kayit: dict) -> None:
    yol.parent.mkdir(parents=True, exist_ok=True)
    with yol.open("a", encoding="utf-8") as f:
        f.write(json.dumps(kayit, ensure_ascii=False) + "\n")


def _jsonl_oku(yol: Path) -> list[dict]:
    if not yol.exists():
        return []
    satirlar: list[dict] = []
    with yol.open("r", encoding="utf-8") as f:
        for satir in f:
            satir = satir.strip()
            if satir:
                try:
                    satirlar.append(json.loads(satir))
                except json.JSONDecodeError:
                    pass
    return satirlar


# ─── Ana Sınıf ────────────────────────────────────────────────────────────────

class AkilliLogger:
    """
    Sistem loglarını, başarılı SQL pattern'lerini ve hata/düzeltme hafızasını yönetir.

    Kullanım::

        logger = AkilliLogger()
        logger.sql_basarisini_kaydet(sorgu, istek, {"satir_sayisi": 120})
        pattern = logger.basarili_pattern_getir("Mart ayı fire raporu")
    """

    def __init__(self, log_klasoru: str | Path | None = None) -> None:
        self.log_klasoru = Path(log_klasoru or _VARSAYILAN_LOG_KLASORU)
        self.log_klasoru.mkdir(parents=True, exist_ok=True)

        self._basari_log = self.log_klasoru / "sql_basarilar.jsonl"
        self._hata_log = self.log_klasoru / "sql_hatalar.jsonl"
        self._sistem_log = self.log_klasoru / "sistem.log"

        # stdlib logger
        self._logger = self._sistem_logger_kur()

    # ── Stdlib Logger Kurulumu ──────────────────────────────────────────────

    def _sistem_logger_kur(self) -> logging.Logger:
        logger = logging.getLogger("akilli_veri_analisti")
        if logger.handlers:
            return logger  # Zaten kurulu

        seviye = getattr(logging, _LOG_SEVIYESI, logging.INFO)
        logger.setLevel(seviye)

        # Dosya handler
        dosya_h = logging.FileHandler(self._sistem_log, encoding="utf-8")
        dosya_h.setFormatter(
            logging.Formatter("%(asctime)s | %(levelname)-8s | %(message)s", "%Y-%m-%d %H:%M:%S")
        )
        logger.addHandler(dosya_h)

        # Konsol handler
        konsol_h = logging.StreamHandler()
        konsol_h.setFormatter(logging.Formatter("[%(levelname)s] %(message)s"))
        logger.addHandler(konsol_h)

        return logger

    # ── Public: Kayıt Metodları ──────────────────────────────────────────────

    def sql_basarisini_kaydet(
        self,
        sorgu: str,
        istek: str,
        meta: dict[str, Any] | None = None,
    ) -> None:
        """Başarılı bir SQL sorgusunu ve tetikleyen isteği JSONL'a yaz."""
        kayit = {
            "tarih": _simdi(),
            "istek": istek.strip(),
            "sorgu": sorgu.strip(),
            "meta": meta or {},
        }
        _jsonl_ekle(self._basari_log, kayit)
        self._logger.info("SQL başarılı kaydedildi | istek: %s | satır: %s", istek[:60], meta)

        # Boyut kontrolü: en eski kayıtları sil
        self._basari_log_kirp()

    def sql_hatasini_kaydet(
        self,
        sorgu: str,
        istek: str,
        hata: str,
        duzeltme: str | None = None,
    ) -> None:
        """Hata veren SQL ve varsa düzeltmesini kaydet."""
        kayit = {
            "tarih": _simdi(),
            "istek": istek.strip(),
            "hatali_sorgu": sorgu.strip(),
            "hata": hata,
            "duzeltme": duzeltme or "",
        }
        _jsonl_ekle(self._hata_log, kayit)
        self._logger.warning("SQL hatası kaydedildi | hata: %s", hata[:120])

    def kritik_uyari_kaydet(self, mesaj: str, kaynak: str = "sistem") -> None:
        """Kritik uyarıyı hem log dosyasına hem konsola yaz."""
        self._logger.critical("[KRITIK] %s — Kaynak: %s", mesaj, kaynak)

    def bilgi_kaydet(self, mesaj: str) -> None:
        """Genel bilgi mesajı."""
        self._logger.info(mesaj)

    def hata_kaydet(self, mesaj: str, exc: Exception | None = None) -> None:
        """Hata mesajı; opsiyonel exception stack trace."""
        if exc:
            self._logger.error("%s | %s: %s", mesaj, type(exc).__name__, exc)
        else:
            self._logger.error(mesaj)

    # ── Public: Hafıza / Öneri ───────────────────────────────────────────────

    def basarili_pattern_getir(self, istek: str, adet: int = 3) -> str:
        """
        Benzer geçmiş isteklere karşılık gelen başarılı SQL'leri döndür.
        Basit kelime eşleştirme kullanır; hafıza büyüdükçe daha iyi çalışır.
        """
        kayitlar = _jsonl_oku(self._basari_log)
        if not kayitlar:
            return ""

        istek_kelimeler = set(re.sub(r"[^\w\s]", "", istek.lower()).split())
        puanlar: list[tuple[int, dict]] = []

        for k in kayitlar:
            kayit_kelimeler = set(re.sub(r"[^\w\s]", "", k.get("istek", "").lower()).split())
            ortak = len(istek_kelimeler & kayit_kelimeler)
            if ortak > 0:
                puanlar.append((ortak, k))

        puanlar.sort(key=lambda x: x[0], reverse=True)
        en_iyi = puanlar[:adet]

        if not en_iyi:
            return ""

        satirlar = ["# Benzer Başarılı SQL Örnekleri (Hafıza)"]
        for _, k in en_iyi:
            satirlar.append(f"-- İstek: {k['istek']}")
            satirlar.append(k["sorgu"])
            satirlar.append("")

        return "\n".join(satirlar)

    def hata_hafizasi_getir(self, adet: int = 5) -> str:
        """Son N hatayı ve düzeltmelerini prompt context olarak döndür."""
        kayitlar = _jsonl_oku(self._hata_log)
        son = kayitlar[-adet:] if len(kayitlar) > adet else kayitlar
        if not son:
            return ""

        satirlar = ["# Son SQL Hataları ve Düzeltmeleri (Hata Hafızası)"]
        for k in son:
            satirlar.append(f"-- Hata: {k['hata']}")
            satirlar.append(f"-- Yanlış SQL: {k['hatali_sorgu']}")
            if k.get("duzeltme"):
                satirlar.append(f"-- Düzeltme: {k['duzeltme']}")
            satirlar.append("")

        return "\n".join(satirlar)

    # ── Public: İstatistik ───────────────────────────────────────────────────

    def hata_istatistikleri(self) -> dict[str, Any]:
        """Toplam başarı/hata sayısı ve en sık hata türlerini döndür."""
        basarilar = _jsonl_oku(self._basari_log)
        hatalar = _jsonl_oku(self._hata_log)

        hata_tipleri: dict[str, int] = {}
        for h in hatalar:
            tip = h.get("hata", "")[:50]
            hata_tipleri[tip] = hata_tipleri.get(tip, 0) + 1

        return {
            "toplam_basari": len(basarilar),
            "toplam_hata": len(hatalar),
            "basari_orani": (
                round(len(basarilar) / (len(basarilar) + len(hatalar)) * 100, 1)
                if (basarilar or hatalar) else 0
            ),
            "en_sik_hatalar": sorted(hata_tipleri.items(), key=lambda x: x[1], reverse=True)[:5],
            "son_aktivite": basarilar[-1]["tarih"] if basarilar else "—",
        }

    def ozet_yazdir(self) -> None:
        """İstatistikleri konsola yazdır."""
        ist = self.hata_istatistikleri()
        print("\n" + "═" * 50)
        print("  📊 Sistem Loglama İstatistikleri")
        print("═" * 50)
        print(f"  ✅ Başarılı SQL  : {ist['toplam_basari']}")
        print(f"  ❌ Hatalı SQL    : {ist['toplam_hata']}")
        print(f"  📈 Başarı Oranı  : %{ist['basari_orani']}")
        print(f"  🕐 Son Aktivite  : {ist['son_aktivite']}")
        if ist["en_sik_hatalar"]:
            print("\n  En Sık Hatalar:")
            for hata, adet in ist["en_sik_hatalar"]:
                print(f"    [{adet}x] {hata}")
        print("═" * 50 + "\n")

    # ── Özel ────────────────────────────────────────────────────────────────

    def _basari_log_kirp(self) -> None:
        """Başarı log'u _MAX_PATTERN_SAYISI'nı aşarsa en eskiyi sil."""
        kayitlar = _jsonl_oku(self._basari_log)
        if len(kayitlar) > _MAX_PATTERN_SAYISI:
            kayitlar = kayitlar[-_MAX_PATTERN_SAYISI:]
            with self._basari_log.open("w", encoding="utf-8") as f:
                for k in kayitlar:
                    f.write(json.dumps(k, ensure_ascii=False) + "\n")
