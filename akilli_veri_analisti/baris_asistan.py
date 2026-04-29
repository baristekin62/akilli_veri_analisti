from __future__ import annotations

import os
import re
import zipfile
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

import pandas as pd
import pyodbc

from .ai_motoru import LlamaCppMotoru
from .config import ModelAyarlari
from .database import GuvensizSqlHatasi, select_sorgusu_mu
from .powerbi_export import PowerBiPaketCiktisi, PowerBiPaketOlusturucu
from .sql_ogrenici import SqlOgrenici
from .loglama import AkilliLogger
from .eposta_bildirici import EpostaBildirici


SQL_KOD_BLOKU_REGEX = re.compile(r"```(?:sql)?\s*(.*?)```", re.IGNORECASE | re.DOTALL)


@dataclass(frozen=True)
class PaketSonucu:
    excel_yolu: Path
    zip_yolu: Path
    satir_sayisi: int
    kolon_sayisi: int

    def metin(self) -> str:
        return (
            f"Islem Basarili: {self.zip_yolu} hazir. "
            f"SatisDatasi satir/kolon: {self.satir_sayisi}/{self.kolon_sayisi}"
        )


class BarisAsistan:
    """Basit pyodbc kullanimini LLM, SQL ogrenme ve paketleme ile birlestiren cephe sinifi."""

    def __init__(
        self,
        conn_str: str | None = None,
        output_path: str | Path | None = None,
        model_path: str | Path | None = None,
        sql_klasoru: str | Path | None = None,
        depofonksiyon_yolu: str | Path | None = None,
        guvenli_mod: bool = True,
    ) -> None:
        self.conn_str = conn_str or os.getenv("BARIS_CONN_STR") or self._env_conn_str_uret()
        self.output_path = Path(output_path or os.getenv("BARIS_OUTPUT_PATH", "C:/Analiz_Raporlari/"))
        self.output_path.mkdir(parents=True, exist_ok=True)
        self.sql_klasoru = Path(sql_klasoru) if sql_klasoru else None
        self.depofonksiyon_yolu = Path(depofonksiyon_yolu or os.getenv("DEPOFONKSIYON_YOLU", "depofonksiyon.txt"))
        self.guvenli_mod = guvenli_mod
        self.SatisDatasi: pd.DataFrame | None = None
        self.sql_ogrenici = SqlOgrenici()
        self.knowledge_base = ""
        self.logger = AkilliLogger()
        self.bildirici = EpostaBildirici.ortamdan_olustur()

        from .ai_motoru import motor_olustur
        self.llm = motor_olustur()

        if self.sql_klasoru:
            self.sql_klasorunden_ogren(self.sql_klasoru)

    def sql_calistir_ve_paketle(self, query: str, dosya_adi: str = "SatisDatasi", bildirim_gonder: bool = False) -> str:
        try:
            SatisDatasi = self.sql_calistir(query)
            sonuc = self.paketle(SatisDatasi, dosya_adi=dosya_adi)
            self.logger.sql_basarisini_kaydet(query, dosya_adi, {"satir_sayisi": sonuc.satir_sayisi})
            if bildirim_gonder:
                self.bildirici.rapor_hazir_bildiri(sonuc.zip_yolu, sonuc.satir_sayisi)
            return sonuc.metin()
        except Exception as hata:
            self.logger.hata_kaydet(str(hata))
            return f"Hata olustu: {hata}"

    def sql_calistir_ve_powerbi_paketle(self, query: str, paket_adi: str = "SatisDatasi") -> str:
        try:
            SatisDatasi = self.sql_calistir(query)
            sonuc = self.powerbi_paketi_olustur(SatisDatasi, paket_adi=paket_adi)
            return sonuc.ozet()
        except Exception as hata:
            return f"Hata olustu: {hata}"

    def sql_calistir(self, query: str) -> pd.DataFrame:
        if self.guvenli_mod and not select_sorgusu_mu(query):
            raise GuvensizSqlHatasi("Guvenli mod yalnizca SELECT/WITH sorgularina izin verir.")

        print(f"[{datetime.now():%Y-%m-%d %H:%M:%S}] Sorgu calistiriliyor...")
        with pyodbc.connect(self.conn_str) as conn:
            self.SatisDatasi = pd.read_sql(query, conn)
        return self.SatisDatasi

    def paketle(self, SatisDatasi: pd.DataFrame, dosya_adi: str = "SatisDatasi") -> PaketSonucu:
        if SatisDatasi.empty:
            raise ValueError("SatisDatasi bos oldugu icin Excel/Zip uretilmedi.")

        guvenli_ad = self._dosya_adi_temizle(dosya_adi)
        excel_name = f"{guvenli_ad}_{datetime.now():%Y%m%d_%H%M}.xlsx"
        full_path = self.output_path / excel_name
        SatisDatasi.to_excel(full_path, index=False)
        print(f"Excel olusturuldu: {full_path}")

        zip_path = full_path.with_suffix(".zip")
        with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zipf:
            zipf.write(full_path, arcname=excel_name)

        return PaketSonucu(
            excel_yolu=full_path,
            zip_yolu=zip_path,
            satir_sayisi=len(SatisDatasi),
            kolon_sayisi=len(SatisDatasi.columns),
        )

    def powerbi_paketi_olustur(self, SatisDatasi: pd.DataFrame, paket_adi: str = "SatisDatasi") -> PowerBiPaketCiktisi:
        return PowerBiPaketOlusturucu(self.output_path).olustur(SatisDatasi, paket_adi=paket_adi, zip_uret=True)

    def sql_klasorunden_ogren(self, sql_klasoru: str | Path) -> str:
        self.sql_klasoru = Path(sql_klasoru)
        oruntuler = self.sql_ogrenici.klasorden_ogren(self.sql_klasoru)
        self.knowledge_base = self.sql_ogrenici.sistem_promptu_uret()
        join_sayisi = sum(len(oruntu.join_bloklari) for oruntu in oruntuler)
        return f"{len(oruntuler)} SQL dosyasi ogrenildi, {join_sayisi} JOIN oruntusu Knowledge Base'e alindi."

    def dogal_dilden_sql_uret(self, istek: str, hata_mesaji: str | None = None, onceki_sql: str | None = None) -> str:
        if self.sql_klasoru and not self.knowledge_base:
            self.sql_klasorunden_ogren(self.sql_klasoru)

        knowledge_base = self.knowledge_base
        if not knowledge_base and self.sql_ogrenici:
            knowledge_base = self.sql_ogrenici.sistem_promptu_uret(istek=istek)

        depofonksiyon = self._depofonksiyon_oku()
        sistem_mesaji = (
            "Sen Baris Tekin icin calisan Mikro ERP odakli Turkce veri muhendisi asistansin. "
            "Baris Tekin Butce ve Stok Muduru. "
            "Gorevin: Kullanicinin istegine gore ya SQL sorgusu uretmek ya da genel bir cevap vermektir.\n\n"
            "KURALLAR:\n"
            "1. Eger kullanici veritabani ile ilgili bir rapor, veri veya analiz istiyorsa, YALNIZCA T-SQL sorgusu dondur.\n"
            "2. Eger kullanici sadece selam veriyorsa, hal hatir soruyorsa veya veritabanina ihtiyac duymayan genel bir soru soruyorsa, cevabina 'SOHBET: ' on ekiyle basla.\n"
            "3. SQL uretirken yalnizca Knowledge Base'deki tablo isimlerini kullan.\n"
            "4. Yanitta aciklama verme, ya SQL dondur ya da 'SOHBET: ...' formatinda cevap dondur.\n\n"
            f"Knowledge Base:\n{knowledge_base or 'Henuz SQL ornegi yuklenmedi.'}\n\n"
            f"Mikro ozel fonksiyon notlari:\n{depofonksiyon or 'depofonksiyon.txt bulunamadi veya bos.'}"
        )

        kullanici_mesaji = istek
        if hata_mesaji:
            kullanici_mesaji += (
                "\n\nOnceki SQL hata verdi. Hatayi analiz edip yalnizca duzeltilmis SQL dondur."
                f"\nHata: {hata_mesaji}"
            )
        if onceki_sql:
            kullanici_mesaji += f"\nOnceki SQL:\n{onceki_sql}"

        ham_yanit = self.llm.tamamla(sistem_mesaji, kullanici_mesaji, max_tokens=1000)
        return self._sql_ayikla(ham_yanit)

    def dogal_dilden_raporla(
        self,
        istek: str,
        dosya_adi: str = "SatisDatasi",
        max_deneme: int = 2,
        bildirim_gonder: bool = False,
        log_callback=None
    ) -> str:
        # Hafızadan benzer SQL var mı?
        gecmis_pattern = self.logger.basarili_pattern_getir(istek)
        if log_callback:
            log_callback(f"Gelen İstek: '{istek}'\n{'Kütüphanede benzer geçmiş bulundu.' if gecmis_pattern else 'İstek analiz ediliyor...'}")
            
        yanit = self.dogal_dilden_sql_uret(istek)
        
        # SOHBET kontrolü
        if yanit.startswith("SOHBET:"):
            if log_callback:
                log_callback("İstek sohbet odaklı algılandı, cevap üretildi.")
            return yanit.replace("SOHBET:", "").strip()

        sql = yanit
        son_hata: Exception | None = None

        for deneme in range(1, max_deneme + 1):
            if log_callback:
                log_callback(f"Deneme {deneme}/{max_deneme}: SQL veritabanında çalıştırılıyor...\n```sql\n{sql}\n```")
                
            try:
                SatisDatasi = self.sql_calistir(sql)
                if log_callback:
                    log_callback(f"Veritabanından {len(SatisDatasi)} satır başarıyla çekildi. Excel ve Power BI paketleri oluşturuluyor...")
                    
                sonuc = self.paketle(SatisDatasi, dosya_adi=dosya_adi)
                self.logger.sql_basarisini_kaydet(sql, istek, {"satir_sayisi": sonuc.satir_sayisi})
                if bildirim_gonder:
                    self.bildirici.rapor_hazir_bildiri(sonuc.zip_yolu, sonuc.satir_sayisi)
                return f"Uretilen SQL:\n```sql\n{sql}\n```\n\n{sonuc.metin()}"
            except Exception as hata:
                son_hata = hata
                self.logger.sql_hatasini_kaydet(sql, istek, str(hata))
                if log_callback:
                    log_callback(f"❌ Hata alındı: {hata}\nYapay zekaya hata mesajı verilerek kod düzeltiliyor...")
                    
                if deneme >= max_deneme:
                    break
                sql_yanit = self.dogal_dilden_sql_uret(istek, hata_mesaji=str(hata), onceki_sql=sql)
                sql = sql_yanit.replace("SOHBET:", "").strip() if sql_yanit.startswith("SOHBET:") else sql_yanit

        if log_callback:
            log_callback("❌ Tüm denemeler başarısız oldu.")
        return f"Rapor uretilemedi. Son hata: {son_hata}"

    def langchain_llm_olustur(self):
        """LangChain ile calismak isteyen kodlar icin opsiyonel LlamaCpp nesnesi."""
        try:
            from langchain_community.llms import LlamaCpp
        except ImportError as hata:
            raise RuntimeError("LangChain LlamaCpp icin `langchain-community` paketi kurulmalidir.") from hata

        parametreler = {
            "model_path": str(self.llm.ayarlar.model_yolu),
            "n_ctx": self.llm.ayarlar.context_window,
            "n_gpu_layers": self.llm.ayarlar.n_gpu_layers,
            "temperature": self.llm.ayarlar.temperature,
            "streaming": True,
            "verbose": False,
        }
        if self.llm.ayarlar.n_threads > 0:
            parametreler["n_threads"] = self.llm.ayarlar.n_threads
        return LlamaCpp(**parametreler)

    @staticmethod
    def _sql_ayikla(ham_yanit: str) -> str:
        # SOHBET ise elleme
        if ham_yanit.strip().startswith("SOHBET:"):
            return ham_yanit.strip()

        eslesme = SQL_KOD_BLOKU_REGEX.search(ham_yanit)
        sql = eslesme.group(1) if eslesme else ham_yanit
        sql = re.sub(r"^\s*SQL\s*:\s*", "", sql.strip(), flags=re.IGNORECASE)
        
        # Eger basinda aciklama metni kaldiysa, ilk SELECT veya WITH kelimesinden sonrasini al
        sql_upper = sql.upper()
        idx_select = sql_upper.find("SELECT ")
        idx_with = sql_upper.find("WITH ")
        
        if idx_select >= 0 and idx_with >= 0:
            baslangic = min(idx_select, idx_with)
        elif idx_select >= 0:
            baslangic = idx_select
        elif idx_with >= 0:
            baslangic = idx_with
        else:
            baslangic = 0
            
        sql = sql[baslangic:].strip()
        return sql.rstrip(";")

    @staticmethod
    def _dosya_adi_temizle(ad: str) -> str:
        temiz = re.sub(r"[^A-Za-z0-9_.-]+", "_", ad.strip())
        return temiz.strip("_") or "SatisDatasi"

    def _depofonksiyon_oku(self) -> str:
        if not self.depofonksiyon_yolu.exists():
            return ""
        return self.depofonksiyon_yolu.read_text(encoding="utf-8-sig", errors="ignore")[:12000]

    @staticmethod
    def _env_conn_str_uret() -> str:
        driver = os.getenv("MIKRO_SQL_DRIVER", "SQL Server")
        server = os.getenv("MIKRO_SQL_SERVER", "YOUR_SERVER_NAME")
        database = os.getenv("MIKRO_SQL_DATABASE", "MikroDB_V16")
        user = os.getenv("MIKRO_SQL_USER")
        password = os.getenv("MIKRO_SQL_PASSWORD")
        trusted = os.getenv("MIKRO_SQL_TRUSTED_CONNECTION", "false").strip().lower() in {"1", "true", "yes", "evet"}

        parcalar = [f"DRIVER={{{driver}}}", f"SERVER={server}", f"DATABASE={database}"]
        if trusted:
            parcalar.append("Trusted_Connection=yes")
        else:
            parcalar.extend([f"UID={user or 'YOUR_USER'}", f"PWD={password or 'YOUR_PASSWORD'}"])
        if os.getenv("MIKRO_SQL_TRUST_SERVER_CERTIFICATE", "true").strip().lower() in {"1", "true", "yes", "evet"}:
            parcalar.append("TrustServerCertificate=yes")
        return ";".join(parcalar) + ";"
