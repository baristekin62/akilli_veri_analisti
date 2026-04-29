from __future__ import annotations

import re
from pathlib import Path
from typing import Iterable

import pandas as pd

from .ai_motoru import LlamaCppMotoru
from .akilli_dataframe import AkilliTabloAnalisti
from .config import UygulamaAyarlari
from .dashboard import SabahOncelikDashboard
from .dashboard_app import DashboardCiktisi, DashboardOlusturucu
from .data_loader import excel_dosyalarini_paralel_oku
from .database import MikroVeritabani
from .file_pipeline import RaporCiktisi, RaporPipeline
from .rag_bellek import RagAramaSonucu, RagBellekIndeksi
from .schema_mapping import SchemaMapping, SchemaMappingOlusturucu
from .sql_ogrenici import SqlOgrenici
from .tahmin import BasitStokTahminleyici, TahminSonucu
from .workflow import IsPlani, OtonomIsAkisi


SQL_KOD_BLOKU_REGEX = re.compile(r"```(?:sql)?\s*(.*?)```", re.IGNORECASE | re.DOTALL)


class VeriAnalistiAsistani:
    def __init__(self, ayarlar: UygulamaAyarlari) -> None:
        self.ayarlar = ayarlar
        self.veritabani = MikroVeritabani(
            ayarlar.veritabani,
            guvenli_mod=ayarlar.performans.guvenli_sql_modu,
        )
        self.llm = LlamaCppMotoru(ayarlar.model)
        self.sql_ogrenici = SqlOgrenici(
            kritik_sql_sayisi=ayarlar.performans.kritik_sql_sayisi,
            max_context_chars=ayarlar.performans.max_sql_context_chars,
        )
        self.tablo_analisti = AkilliTabloAnalisti(pandasai_aktif=ayarlar.performans.pandasai_aktif)
        self.dashboard = SabahOncelikDashboard(self.veritabani)
        self.rag_bellek = RagBellekIndeksi(
            indeks_klasoru=ayarlar.dosya.rag_indeks_klasoru,
            embedding_modeli=ayarlar.performans.fastembed_modeli,
        )
        self.schema_mapping_olusturucu = SchemaMappingOlusturucu()
        self.schema_mapping: SchemaMapping | None = None
        self.tahminleyici = BasitStokTahminleyici()
        self.SatisDatasi: dict[str, pd.DataFrame] = {}

    def excel_yukle(self, yollar: Iterable[str | Path]) -> dict[str, pd.DataFrame]:
        self.SatisDatasi.update(
            excel_dosyalarini_paralel_oku(
                yollar,
                max_workers=self.ayarlar.performans.excel_max_workers,
            )
        )
        return self.SatisDatasi

    def sql_klasorunden_ogren(self, klasor: str | Path) -> str:
        oruntuler = self.sql_ogrenici.klasorden_ogren(klasor)
        self.schema_mapping = self.schema_mapping_olusturucu.klasorden_olustur(klasor)
        tablo_sayisi = len({tablo for oruntu in oruntuler for tablo in oruntu.tablo_adlari})
        join_sayisi = sum(len(oruntu.join_bloklari) for oruntu in oruntuler)
        return (
            f"{len(oruntuler)} SQL dosyasi okundu, {tablo_sayisi} tablo adi ve {join_sayisi} JOIN oruntusu bellekte tutuldu. "
            f"Schema mapping iliski sayisi: {len(self.schema_mapping.iliskiler)}"
        )

    def dokuman_indeksi_kur(self, dokuman_klasoru: str | Path | None = None) -> str:
        klasor = Path(dokuman_klasoru) if dokuman_klasoru else self.ayarlar.dosya.dokuman_klasoru
        dokuman_sayisi = self.rag_bellek.kur(klasor)
        return f"{dokuman_sayisi} dokuman/sayfa RAG bellegine indekslendi: {self.ayarlar.dosya.rag_indeks_klasoru}"

    def dokumanlarda_ara(self, soru: str, adet: int = 5) -> list[RagAramaSonucu]:
        return self.rag_bellek.ara(soru, adet=adet)

    def sorgu_uret(self, kullanici_istegi: str) -> str:
        sistem_mesaji = (
            "Sen Mikro ERP uzerinde calisan Turkce konusan kidemli veri analisti asistanisin. "
            "Kullanici Baris Tekin; rolu Butce ve Stok Muduru. "
            "Yalnizca SQL Server uyumlu, okunabilir ve performansli SELECT sorgusu uret. "
            "Tablo ve alias adlarini verilen orneklerdeki basarili JOIN mantigina gore sec. "
            "Cevapta aciklama verme, sadece SQL dondur.\n\n"
            f"{self.sql_ogrenici.sistem_promptu_uret()}"
        )
        if self.schema_mapping is not None:
            sistem_mesaji += "\n\n" + self.schema_mapping.prompt_ozeti()
        ham_yanit = self.llm.tamamla(sistem_mesaji, kullanici_istegi, max_tokens=900)
        return self._sql_ayikla(ham_yanit)

    def sorgula_ve_analiz_et(self, kullanici_istegi: str, limit: int = 5000) -> str:
        sql = self.sorgu_uret(kullanici_istegi)
        sonuc = self.veritabani.select_calistir(sql, limit=limit)
        self.SatisDatasi["SatisDatasi"] = sonuc
        analiz_sorusu = (
            f"Kullanici istegi: {kullanici_istegi}\n"
            "Bu sorgu sonucunu Turkce, yonetici ozeti gibi yorumla. "
            "Sayi, risk ve aksiyon onerilerini net ver."
        )
        analiz = self.tablo_analisti.sor(sonuc, analiz_sorusu)
        return f"Uretilen SQL:\n{sql}\n\nAnaliz:\n{analiz}"

    def bellekteki_tabloya_sor(self, tablo_adi: str, soru: str) -> str:
        if tablo_adi not in self.SatisDatasi:
            mevcut = ", ".join(self.SatisDatasi) or "henuz tablo yok"
            return f"'{tablo_adi}' adli tablo bulunamadi. Mevcut tablolar: {mevcut}"
        return self.tablo_analisti.sor(self.SatisDatasi[tablo_adi], soru)

    def sabah_dashboardu(self, tablo_adi: str | None = None) -> str:
        tablo = self.SatisDatasi.get(tablo_adi) if tablo_adi else None
        return self.dashboard.metin_uret(tablo)

    def rapor_excel_zip_uret(
        self,
        tablo_adi: str = "SatisDatasi",
        cikti_klasoru: str | Path | None = None,
        rapor_adi: str = "SatisDatasi_Raporu",
        analiz_metni: str | None = None,
    ) -> RaporCiktisi:
        tablo = self._tabloyu_getir(tablo_adi)
        hedef_klasor = Path(cikti_klasoru) if cikti_klasoru else self.ayarlar.dosya.cikti_klasoru
        return RaporPipeline(hedef_klasor).excel_ve_zip_uret(tablo, rapor_adi=rapor_adi, analiz_metni=analiz_metni)

    def dashboard_web_hazirla(
        self,
        tablo_adi: str = "SatisDatasi",
        cikti_klasoru: str | Path | None = None,
        baslik: str = "SatisDatasi Dashboard",
    ) -> DashboardCiktisi:
        tablo = self._tabloyu_getir(tablo_adi)
        hedef_klasor = Path(cikti_klasoru) if cikti_klasoru else self.ayarlar.dosya.cikti_klasoru
        return DashboardOlusturucu(hedef_klasor).hazirla(tablo, baslik=baslik, port=self.ayarlar.dosya.streamlit_port)

    def stok_tahmini_yap(
        self,
        tablo_adi: str,
        tarih_kolonu: str,
        deger_kolonu: str,
        hedef_tarih: str,
    ) -> TahminSonucu:
        tablo = self._tabloyu_getir(tablo_adi)
        return self.tahminleyici.tahmin_et(tablo, tarih_kolonu, deger_kolonu, hedef_tarih)

    def is_plani_olustur(self, istek: str, dashboard: bool = False) -> IsPlani:
        return OtonomIsAkisi(self).plan_olustur(istek, dashboard=dashboard)

    def otonom_rapor_calistir(
        self,
        istek: str,
        sql_klasoru: str | Path | None,
        cikti_klasoru: str | Path,
        dashboard: bool = False,
        limit: int = 5000,
    ) -> str:
        sonuc = OtonomIsAkisi(self).calistir(
            istek=istek,
            sql_klasoru=sql_klasoru,
            cikti_klasoru=cikti_klasoru,
            dashboard=dashboard,
            limit=limit,
        )
        return sonuc.metin()

    def stream_cevapla(self, kullanici_mesaji: str) -> Iterable[str]:
        sistem_mesaji = (
            "Turkce cevap veren, Mikro ERP ve finansal veri analizi bilen bir asistansin. "
            "Kullanici Baris Tekin; rolu Butce ve Stok Muduru. "
            "Kisa, aksiyon odakli ve sayisal cevaplar ver."
        )
        yield from self.llm.tamamla_stream(sistem_mesaji, kullanici_mesaji)

    @staticmethod
    def _sql_ayikla(ham_yanit: str) -> str:
        eslesme = SQL_KOD_BLOKU_REGEX.search(ham_yanit)
        sql = eslesme.group(1) if eslesme else ham_yanit
        sql = sql.strip()
        sql = re.sub(r"^\s*SQL\s*:\s*", "", sql, flags=re.IGNORECASE)
        return sql.rstrip(";") + ";"

    def _tabloyu_getir(self, tablo_adi: str) -> pd.DataFrame:
        if tablo_adi not in self.SatisDatasi:
            mevcut = ", ".join(self.SatisDatasi) or "henuz tablo yok"
            raise KeyError(f"'{tablo_adi}' adli tablo bulunamadi. Mevcut tablolar: {mevcut}")
        return self.SatisDatasi[tablo_adi]
