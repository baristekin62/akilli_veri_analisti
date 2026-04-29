"""
eposta_bildirici.py — SMTP E-posta, Telegram ve WhatsApp Bildirim Modülü

Gmail App Password, Outlook/Office 365 veya herhangi bir SMTP sunucusuyla
çalışır. Opsiyonel olarak Telegram Bot API ile anlık bildirim gönderir.

.env değişkenleri:
    SMTP_HOST          = smtp.gmail.com
    SMTP_PORT          = 587
    SMTP_USER          = baristekin@gmail.com
    SMTP_PASS          = xxxx-xxxx-xxxx-xxxx   (Gmail App Password)
    BILDIRIM_ALICILARI = baris@firma.com,mudur@firma.com
    TELEGRAM_TOKEN     = (opsiyonel)
    TELEGRAM_CHAT_ID   = (opsiyonel)
    WHATSAPP_NUMARA    = +905xxxxxxxxx  (opsiyonel, uluslararası format)
"""
from __future__ import annotations

import os
import smtplib
import ssl
from dataclasses import dataclass, field
from email import encoders
from email.mime.base import MIMEBase
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from pathlib import Path
from typing import Sequence


# ─── Yapılandırma ────────────────────────────────────────────────────────────

@dataclass(frozen=True)
class EpostaAyarlari:
    host: str = "smtp.gmail.com"
    port: int = 587
    kullanici: str = ""
    sifre: str = ""
    varsayilan_alicilar: list[str] = field(default_factory=list)
    gonderen_ad: str = "Dijital Müdür Yardımcısı"

    @classmethod
    def ortamdan_oku(cls) -> "EpostaAyarlari":
        alicilar_raw = os.getenv("BILDIRIM_ALICILARI", "")
        alicilar = [a.strip() for a in alicilar_raw.split(",") if a.strip()]
        return cls(
            host=os.getenv("SMTP_HOST", "smtp.gmail.com"),
            port=int(os.getenv("SMTP_PORT", "587")),
            kullanici=os.getenv("SMTP_USER", ""),
            sifre=os.getenv("SMTP_PASS", ""),
            varsayilan_alicilar=alicilar,
            gonderen_ad=os.getenv("SMTP_GONDEREN_AD", "Dijital Müdür Yardımcısı"),
        )

    @property
    def aktif(self) -> bool:
        """SMTP bilgileri doluysa True döner."""
        return bool(self.kullanici and self.sifre)


@dataclass(frozen=True)
class TelegramAyarlari:
    token: str = ""
    chat_id: str = ""

    @classmethod
    def ortamdan_oku(cls) -> "TelegramAyarlari":
        return cls(
            token=os.getenv("TELEGRAM_TOKEN", ""),
            chat_id=os.getenv("TELEGRAM_CHAT_ID", ""),
        )

    @property
    def aktif(self) -> bool:
        return bool(self.token and self.chat_id)


# ─── Gönderim Sonucu ─────────────────────────────────────────────────────────

@dataclass
class GonderimSonucu:
    basarili: bool
    mesaj: str
    kanal: str  # "smtp" | "telegram" | "kuru_calistir"

    def __str__(self) -> str:
        durum = "✅" if self.basarili else "❌"
        return f"{durum} [{self.kanal.upper()}] {self.mesaj}"


# ─── Ana Sınıf ────────────────────────────────────────────────────────────────

class EpostaBildirici:
    """
    SMTP ve Telegram üzerinden bildirim gönderir.

    Kullanım::

        bildirici = EpostaBildirici.ortamdan_olustur()
        bildirici.rapor_hazir_bildiri(zip_yolu, satir_sayisi=1250)
        bildirici.kritik_uyari_gonder("Stok 8 adete düştü!", urun="Hammadde A")
    """

    def __init__(
        self,
        eposta: EpostaAyarlari | None = None,
        telegram: TelegramAyarlari | None = None,
        kuru_calistir: bool = False,
    ) -> None:
        self.eposta = eposta or EpostaAyarlari.ortamdan_oku()
        self.telegram = telegram or TelegramAyarlari.ortamdan_oku()
        self.kuru_calistir = kuru_calistir  # True → gerçek gönderim yok, sadece log

    @classmethod
    def ortamdan_olustur(cls, kuru_calistir: bool = False) -> "EpostaBildirici":
        return cls(
            eposta=EpostaAyarlari.ortamdan_oku(),
            telegram=TelegramAyarlari.ortamdan_oku(),
            kuru_calistir=kuru_calistir,
        )

    # ── Yüksek Seviye Metodlar ───────────────────────────────────────────────

    def rapor_hazir_bildiri(
        self,
        zip_yolu: str | Path,
        satir_sayisi: int = 0,
        alicilar: list[str] | None = None,
        dosya_ekle: bool = True,
    ) -> list[GonderimSonucu]:
        """Rapor hazır olduğunda e-posta (+ opsiyonel Telegram) gönder."""
        zip_yolu = Path(zip_yolu)
        konu = f"📊 Rapor Hazır: {zip_yolu.stem}"
        govde = (
            f"Sayın Barış Bey,\n\n"
            f"Talep ettiğiniz rapor hazırlanmıştır.\n\n"
            f"  📁 Dosya      : {zip_yolu.name}\n"
            f"  📋 Kayıt Sayısı: {satir_sayisi:,}\n"
            f"  📅 Tarih      : {self._simdi()}\n\n"
            f"Dosyayı ekte bulabilirsiniz.\n\n"
            f"Saygılarımla,\nDijital Müdür Yardımcısı"
        )
        ekler = [zip_yolu] if (dosya_ekle and zip_yolu.exists()) else []
        sonuclar: list[GonderimSonucu] = []

        sonuclar.append(self.smtp_gonder(konu, govde, ekler=ekler, alicilar=alicilar))

        if self.telegram.aktif:
            telegram_mesaj = (
                f"📊 *Rapor Hazır*\n"
                f"📁 `{zip_yolu.name}`\n"
                f"📋 {satir_sayisi:,} kayıt\n"
                f"🕐 {self._simdi()}"
            )
            sonuclar.append(self.telegram_gonder(telegram_mesaj))

        return sonuclar

    def kritik_uyari_gonder(
        self,
        mesaj: str,
        alicilar: list[str] | None = None,
        **detaylar,
    ) -> list[GonderimSonucu]:
        """Kritik stok/kural uyarısı gönder (e-posta + Telegram)."""
        konu = f"🚨 KRİTİK UYARI — {self._simdi()}"
        govde_satirlari = [
            "Sayın Barış Bey,\n",
            f"Kritik bir durum tespit edildi:\n",
            f"  ⚠️  {mesaj}\n",
        ]
        for k, v in detaylar.items():
            govde_satirlari.append(f"  • {k}: {v}")
        govde_satirlari += [
            f"\n  🕐 Tarih: {self._simdi()}\n",
            "Saygılarımla,\nDijital Müdür Yardımcısı",
        ]
        govde = "\n".join(govde_satirlari)

        sonuclar: list[GonderimSonucu] = []
        sonuclar.append(self.smtp_gonder(konu, govde, alicilar=alicilar))

        if self.telegram.aktif:
            telegram_mesaj = (
                f"🚨 *KRİTİK UYARI*\n"
                f"⚠️ {mesaj}\n"
            )
            for k, v in detaylar.items():
                telegram_mesaj += f"• {k}: {v}\n"
            telegram_mesaj += f"🕐 {self._simdi()}"
            sonuclar.append(self.telegram_gonder(telegram_mesaj))

        return sonuclar

    # ── Temel SMTP ───────────────────────────────────────────────────────────

    def smtp_gonder(
        self,
        konu: str,
        govde: str,
        ekler: Sequence[str | Path] = (),
        alicilar: list[str] | None = None,
        html_govde: str | None = None,
    ) -> GonderimSonucu:
        """
        SMTP ile e-posta gönder.

        Args:
            konu:       E-posta konusu
            govde:      Düz metin gövde
            ekler:      Eklenecek dosya yolları listesi
            alicilar:   Alıcı listesi (None → .env'den oku)
            html_govde: HTML formatında gövde (opsiyonel, düz metin ile birlikte)
        """
        alicilar = alicilar or self.eposta.varsayilan_alicilar
        if not alicilar:
            return GonderimSonucu(False, "Alıcı listesi boş — .env BILDIRIM_ALICILARI tanımlayın.", "smtp")

        if self.kuru_calistir:
            print(f"[KURU ÇALIŞTIR] E-posta → {alicilar} | Konu: {konu}")
            return GonderimSonucu(True, f"Kuru çalıştır — alıcılar: {alicilar}", "kuru_calistir")

        if not self.eposta.aktif:
            return GonderimSonucu(False, "SMTP kimlik bilgileri eksik — .env SMTP_USER/SMTP_PASS tanımlayın.", "smtp")

        try:
            mesaj = MIMEMultipart("mixed")
            mesaj["From"] = f"{self.eposta.gonderen_ad} <{self.eposta.kullanici}>"
            mesaj["To"] = ", ".join(alicilar)
            mesaj["Subject"] = konu

            # Gövde: Hem düz metin hem HTML
            alternativ = MIMEMultipart("alternative")
            alternativ.attach(MIMEText(govde, "plain", "utf-8"))
            if html_govde:
                alternativ.attach(MIMEText(html_govde, "html", "utf-8"))
            mesaj.attach(alternativ)

            # Ekler
            for ek_yol in ekler:
                ek_yol = Path(ek_yol)
                if not ek_yol.exists():
                    continue
                with ek_yol.open("rb") as f:
                    parca = MIMEBase("application", "octet-stream")
                    parca.set_payload(f.read())
                encoders.encode_base64(parca)
                parca.add_header(
                    "Content-Disposition",
                    f"attachment; filename={ek_yol.name}",
                )
                mesaj.attach(parca)

            context = ssl.create_default_context()
            with smtplib.SMTP(self.eposta.host, self.eposta.port) as server:
                server.ehlo()
                server.starttls(context=context)
                server.login(self.eposta.kullanici, self.eposta.sifre)
                server.sendmail(self.eposta.kullanici, alicilar, mesaj.as_bytes())

            return GonderimSonucu(True, f"E-posta gönderildi → {', '.join(alicilar)}", "smtp")

        except smtplib.SMTPAuthenticationError:
            return GonderimSonucu(
                False,
                "Gmail kimlik doğrulama hatası. 'App Password' kullandığınızdan emin olun.",
                "smtp",
            )
        except Exception as hata:
            return GonderimSonucu(False, f"SMTP hatası: {hata}", "smtp")

    # ── Telegram ─────────────────────────────────────────────────────────────

    def telegram_gonder(self, mesaj: str) -> GonderimSonucu:
        """Telegram Bot API ile mesaj gönder."""
        if self.kuru_calistir:
            print(f"[KURU ÇALIŞTIR] Telegram → chat_id={self.telegram.chat_id} | {mesaj[:80]}")
            return GonderimSonucu(True, "Kuru çalıştır — Telegram.", "kuru_calistir")

        if not self.telegram.aktif:
            return GonderimSonucu(False, "Telegram ayarları eksik — .env TELEGRAM_TOKEN/CHAT_ID tanımlayın.", "telegram")

        try:
            import urllib.parse
            import urllib.request

            url = f"https://api.telegram.org/bot{self.telegram.token}/sendMessage"
            veri = urllib.parse.urlencode({
                "chat_id": self.telegram.chat_id,
                "text": mesaj,
                "parse_mode": "Markdown",
            }).encode("utf-8")

            with urllib.request.urlopen(url, data=veri, timeout=10) as r:
                if r.status == 200:
                    return GonderimSonucu(True, "Telegram mesajı gönderildi.", "telegram")
                return GonderimSonucu(False, f"Telegram HTTP {r.status}", "telegram")

        except Exception as hata:
            return GonderimSonucu(False, f"Telegram hatası: {hata}", "telegram")

    # ── WhatsApp ─────────────────────────────────────────────────────────────

    def whatsapp_gonder(
        self,
        mesaj: str,
        numara: str | None = None,
        saat: int | None = None,
        dakika: int | None = None,
    ) -> GonderimSonucu:
        """
        WhatsApp Web üzerinden mesaj gönder (pywhatkit kullanır).

        Args:
            mesaj:   Gönderilecek metin
            numara:  Uluslararası format (+905xxxxxxxxx). None → .env WHATSAPP_NUMARA
            saat:    Gönderim saati (None → hemen/1dk sonra)
            dakika:  Gönderim dakikası
        """
        numara = numara or os.getenv("WHATSAPP_NUMARA", "")
        if not numara:
            return GonderimSonucu(False, "WhatsApp numarası eksik — .env WHATSAPP_NUMARA tanımlayın.", "whatsapp")

        if self.kuru_calistir:
            print(f"[KURU ÇALIŞTIR] WhatsApp → {numara} | {mesaj[:80]}")
            return GonderimSonucu(True, f"Kuru çalıştır — WhatsApp: {numara}", "kuru_calistir")

        try:
            import pywhatkit as pwk
            from datetime import datetime, timedelta

            if saat is None or dakika is None:
                # 1 dakika sonra gönder (pywhatkit minimum bekleme)
                gelecek = datetime.now() + timedelta(minutes=1)
                saat, dakika = gelecek.hour, gelecek.minute

            pwk.sendwhatmsg(
                numara,
                mesaj,
                saat,
                dakika,
                wait_time=15,
                tab_close=True,
                close_time=3,
            )
            return GonderimSonucu(True, f"WhatsApp mesajı gönderildi → {numara}", "whatsapp")

        except ImportError:
            return GonderimSonucu(
                False,
                "pywhatkit kurulu değil. Kurmak için: pip install pywhatkit",
                "whatsapp",
            )
        except Exception as hata:
            return GonderimSonucu(False, f"WhatsApp hatası: {hata}", "whatsapp")

    def whatsapp_rapor_bildiri(self, zip_adi: str, satir_sayisi: int, numara: str | None = None) -> GonderimSonucu:
        """Rapor hazır olduğunda WhatsApp mesajı gönder."""
        mesaj = (
            f"📊 *Rapor Hazır!*\n"
            f"📁 {zip_adi}\n"
            f"📋 {satir_sayisi:,} kayıt\n"
            f"🕐 {self._simdi()}\n"
            f"_(Dijital Müdür Yardımcısı)_"
        )
        return self.whatsapp_gonder(mesaj, numara=numara)

    def whatsapp_kritik_uyari(self, mesaj: str, numara: str | None = None) -> GonderimSonucu:
        """Kritik uyarı için WhatsApp mesajı gönder."""
        tam_mesaj = f"🚨 *KRİTİK UYARI*\n⚠️ {mesaj}\n🕐 {self._simdi()}"
        return self.whatsapp_gonder(tam_mesaj, numara=numara)

    # ── Yardımcı ────────────────────────────────────────────────────────────

    @staticmethod
    def _simdi() -> str:
        from datetime import datetime
        return datetime.now().strftime("%d.%m.%Y %H:%M")

    def durum_yazdir(self) -> None:
        """SMTP, Telegram ve WhatsApp yapılandırma durumunu göster."""
        print("\n" + "═" * 50)
        print("  📧 Bildirim Sistemi Durumu")
        print("═" * 50)
        smtp_durum = "✅ Aktif" if self.eposta.aktif else "❌ Yapılandırılmamış"
        tg_durum = "✅ Aktif" if self.telegram.aktif else "⚠️  Opsiyonel (yapılandırılmamış)"
        wa_numara = os.getenv("WHATSAPP_NUMARA", "")
        wa_durum = f"✅ Aktif ({wa_numara})" if wa_numara else "⚠️  Opsiyonel (yapılandırılmamış)"
        print(f"  SMTP/E-posta : {smtp_durum}")
        if self.eposta.aktif:
            print(f"    Sunucu     : {self.eposta.host}:{self.eposta.port}")
            print(f"    Hesap      : {self.eposta.kullanici}")
            print(f"    Alıcılar   : {', '.join(self.eposta.varsayilan_alicilar)}")
        print(f"  Telegram     : {tg_durum}")
        print(f"  WhatsApp     : {wa_durum}")
        print(f"  Kuru Çalıştır: {'Evet' if self.kuru_calistir else 'Hayır'}")
        print("═" * 50 + "\n")
