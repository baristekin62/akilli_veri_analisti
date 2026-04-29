from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

from dotenv import load_dotenv

from .baris_asistan import BarisAsistan
from .workflow import IsAdimi, IsPlani


@dataclass(frozen=True)
class BilgiIhtiyaci:
    konu: str
    soru: str
    neden: str

    def satir(self) -> str:
        return f"- {self.konu}: {self.soru} Neden: {self.neden}"


@dataclass
class AgenticSonuc:
    plan: IsPlani
    bilgi_ihtiyaclari: list[BilgiIhtiyaci] = field(default_factory=list)
    mesajlar: list[str] = field(default_factory=list)

    def metin(self) -> str:
        parcalar = [self.plan.metin()]
        if self.bilgi_ihtiyaclari:
            parcalar.append("Baris, ilerlemek icin senden su bilgileri istemem gerekiyor:\n" + "\n".join(i.satir() for i in self.bilgi_ihtiyaclari))
        parcalar.extend(self.mesajlar)
        return "\n\n".join(parcalar)


class AgenticMikroAnalist:
    """Planla -> Uygula -> Isle -> Sun akisini yoneten otonom katman."""

    def __init__(
        self,
        env_yolu: str | Path | None = ".env",
        sql_klasoru: str | Path | None = None,
        dokuman_klasoru: str | Path | None = None,
        depofonksiyon_yolu: str | Path = "depofonksiyon.txt",
        output_path: str | Path = "C:/Analiz_Raporlari/",
    ) -> None:
        if env_yolu:
            load_dotenv(env_yolu)
        self.env_yolu = Path(env_yolu) if env_yolu else None
        self.sql_klasoru = Path(sql_klasoru) if sql_klasoru else None
        self.dokuman_klasoru = Path(dokuman_klasoru) if dokuman_klasoru else None
        self.depofonksiyon_yolu = Path(depofonksiyon_yolu)
        self.output_path = Path(output_path)

    def planla(self, istek: str, dashboard: bool = False, powerbi: bool = False, tahmin: bool = False) -> IsPlani:
        dokuman = self._dokuman_aciklamasi()
        adimlar = [
            IsAdimi(1, "Planla", f"{dokuman} okunacak; Mikro ERP tablo ve JOIN ornekleri kontrol edilecek."),
            IsAdimi(2, "Uygula", "Istek T-SQL SELECT sorgusuna cevrilecek ve Mikro SQL Server uzerinde calistirilacak."),
            IsAdimi(3, "Isle", "Sonuc SatisDatasi DataFrame'ine alinacak, Excel'e yazilacak ve zip arsivine sikistirilacak."),
        ]
        if dashboard or "dashboard" in istek.lower():
            adimlar.append(IsAdimi(4, "Sun", "Plotly grafiklerini iceren Streamlit dashboard dosyalari hazirlanacak."))
        elif powerbi:
            adimlar.append(IsAdimi(4, "Sun", "Power BI uyumlu CSV, Excel, Parquet ve schema paketi uretilecek."))
        else:
            adimlar.append(IsAdimi(4, "Sun", "Dosya yollari ve SatisDatasi ozeti raporlanacak."))
        if tahmin or self._tahmin_istegi_mi(istek):
            adimlar.append(IsAdimi(5, "Tahmin", "Gecmis satis verisi uygunsa lineer regresyon ile gelecek ay tahmini hesaplanacak."))
        return IsPlani("Otonom Mikro ERP Analisti Is Plani", adimlar)

    def bilgi_ihtiyaclarini_bul(self, istek: str, tahmin: bool = False) -> list[BilgiIhtiyaci]:
        ihtiyaclar: list[BilgiIhtiyaci] = []
        conn_str = os.getenv("BARIS_CONN_STR")

        if not conn_str and not self._env_sql_bilgisi_var():
            ihtiyaclar.append(
                BilgiIhtiyaci(
                    "SQL baglantisi",
                    "`python -m akilli_veri_analisti.cli sql-baglanti` komutunu calistirip baglantiyi test eder misin?",
                    "Veriyi cekebilmem icin Mikro SQL Server baglantisi dogrulanmali.",
                )
            )

        if self.sql_klasoru is None or not self.sql_klasoru.exists():
            ihtiyaclar.append(
                BilgiIhtiyaci(
                    "Basarili SQL ornekleri",
                    "ABC_Analizi.sql, 7GunlukFireAnalizi.sql gibi dosyalarin bulundugu klasor yolunu verir misin?",
                    "JOIN mantigini ve Mikro tablo iliskilerini oradan ogrenmem gerekiyor.",
                )
            )

        if self.depofonksiyon_yolu and not self.depofonksiyon_yolu.exists():
            ihtiyaclar.append(
                BilgiIhtiyaci(
                    "Mikro ozel fonksiyonlari",
                    "depofonksiyon.txt dosyasini veya Mikro fonksiyon notlarini ekler misin?",
                    "SQL hata alirsa dbo.fn_StokEldeKalan gibi fonksiyonlari dogru kullanabilmem icin gerekli.",
                )
            )

        if (tahmin or self._tahmin_istegi_mi(istek)) and not self._kolon_adi_ipucu_var(istek):
            ihtiyaclar.append(
                BilgiIhtiyaci(
                    "Tahmin kolonlari",
                    "Tahmin icin tarih kolonu ve satis/tutar kolonu adlarini soyler misin?",
                    "Lineer regresyonun hangi zaman ve hedef degiskenle calisacagini bilmem gerekiyor.",
                )
            )

        if "depo" in istek.lower() and not any(karakter.isdigit() for karakter in istek):
            ihtiyaclar.append(
                BilgiIhtiyaci(
                    "Depo filtresi",
                    "Hangi depo numarasi veya depo grubu icin analiz yapayim?",
                    "Mikro stok sorgularinda depo filtresi sonucu ciddi degistirir.",
                )
            )

        return ihtiyaclar

    def calistir(
        self,
        istek: str,
        dashboard: bool = False,
        powerbi: bool = False,
        tahmin: bool = False,
        onayli: bool = False,
    ) -> AgenticSonuc:
        plan = self.planla(istek, dashboard=dashboard, powerbi=powerbi, tahmin=tahmin)
        ihtiyaclar = self.bilgi_ihtiyaclarini_bul(istek, tahmin=tahmin)
        if ihtiyaclar:
            return AgenticSonuc(plan=plan, bilgi_ihtiyaclari=ihtiyaclar)
        if not onayli:
            return AgenticSonuc(plan=plan, mesajlar=["Onay bekleniyor. Devam etmek icin komutta `--onayla` kullanabilir veya CLI sorusuna evet diyebilirsin."])

        asistan = BarisAsistan(
            output_path=self.output_path,
            sql_klasoru=self.sql_klasoru,
            depofonksiyon_yolu=self.depofonksiyon_yolu,
        )
        mesaj = asistan.dogal_dilden_raporla(istek, dosya_adi="SatisDatasi")
        mesajlar = [mesaj]
        if powerbi and asistan.SatisDatasi is not None:
            mesajlar.append(asistan.powerbi_paketi_olustur(asistan.SatisDatasi, paket_adi="SatisDatasi").ozet())
        if dashboard:
            mesajlar.append("Dashboard icin: `python -m akilli_veri_analisti.cli dashboard-web <olusan_excel_yolu> --calistir`")
        return AgenticSonuc(plan=plan, mesajlar=mesajlar)

    def _dokuman_aciklamasi(self) -> str:
        parcalar: list[str] = []
        if self.sql_klasoru:
            parcalar.append(f"SQL ornekleri: {self.sql_klasoru}")
        if self.dokuman_klasoru:
            parcalar.append(f"RAG dokumanlari: {self.dokuman_klasoru}")
        if self.depofonksiyon_yolu:
            parcalar.append(f"Mikro fonksiyon notlari: {self.depofonksiyon_yolu}")
        return ", ".join(parcalar) if parcalar else "Verilen dokuman kaynaklari"

    @staticmethod
    def _tahmin_istegi_mi(istek: str) -> bool:
        kucuk = istek.lower()
        return any(kelime in kucuk for kelime in ("tahmin", "gelecek ay", "hedef", "predict", "forecast"))

    @staticmethod
    def _kolon_adi_ipucu_var(istek: str) -> bool:
        kucuk = istek.lower()
        return any(kelime in kucuk for kelime in ("tarih kolonu", "satis kolonu", "tutar kolonu", "kolon"))

    @staticmethod
    def _env_sql_bilgisi_var() -> bool:
        return bool(os.getenv("MIKRO_SQL_SERVER") and os.getenv("MIKRO_SQL_DATABASE"))
