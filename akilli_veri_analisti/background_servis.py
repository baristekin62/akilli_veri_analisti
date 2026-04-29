"""
background_servis.py — Arka Plan Outlook İzleyici ve Windows Bildirim Servisi

Arka planda çalışır, Outlook gelen kutusunu izler ve yeni e-postalar
geldiğinde Windows sistem tepsisinde baloncuk bildirimi gösterir.

Kurulum:
    pip install pywin32 winotify pystray pillow schedule
"""
from __future__ import annotations

import os
import threading
import time
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from pathlib import Path
from typing import Callable


# ─── Yapılandırma ─────────────────────────────────────────────────────────────

OUTLOOK_KONTROL_SURESI = int(os.getenv("OUTLOOK_KONTROL_SURESI", "60"))  # saniye
BILDIRIM_SURE = int(os.getenv("BILDIRIM_SURE", "8"))                      # saniye
KRITIK_KELIMELER = os.getenv("KRITIK_KELIMELER", "acil,kritik,urgent,stok,ödeme,borç").split(",")
SON_EMAIL_DOSYASI = Path(os.getenv("LOG_KLASORU", "C:/Analiz_Raporlari/logs")) / "son_email.txt"


# ─── Veri Yapısı ─────────────────────────────────────────────────────────────

@dataclass
class EmailOzet:
    gonderen: str
    konu: str
    ozet: str
    alindi: datetime
    kritik: bool = False
    okundu: bool = False

    @property
    def zaman_etiketi(self) -> str:
        simdi = datetime.now()
        fark = simdi - self.alindi
        if fark < timedelta(hours=1):
            return f"{int(fark.total_seconds() // 60)} dk önce"
        elif fark < timedelta(days=1):
            return f"{int(fark.total_seconds() // 3600)} sa önce"
        return self.alindi.strftime("%d.%m %H:%M")

    def bildirim_metni(self) -> str:
        ikon = "🚨" if self.kritik else "📧"
        return f"{ikon} {self.gonderen[:30]}\n{self.konu[:60]}\n{self.ozet[:120]}"


# ─── Outlook Bağlantısı ──────────────────────────────────────────────────────

class OutlookIzleyici:
    """
    Outlook gelen kutusunu izler ve yeni e-postaları tespit eder.
    win32com.client ile çalışır (pywin32 gerekli).
    """

    def __init__(self) -> None:
        self._outlook = None
        self._son_kontrol = datetime.now() - timedelta(minutes=5)
        self._bulunan_emailler: list[EmailOzet] = []

    def _outlook_baglan(self):
        if self._outlook is not None:
            return self._outlook
        try:
            import win32com.client
            self._outlook = win32com.client.Dispatch("Outlook.Application")
            return self._outlook
        except ImportError:
            raise RuntimeError(
                "pywin32 kurulu değil.\n"
                "Kurmak için: pip install pywin32\n"
                "Ardından: python -m pywin32_postinstall -install"
            )
        except Exception as hata:
            raise RuntimeError(f"Outlook bağlantı hatası: {hata}")

    def yeni_emailleri_kontrol_et(self) -> list[EmailOzet]:
        """Son kontrolden bu yana gelen yeni e-postaları döndür."""
        try:
            outlook = self._outlook_baglan()
            ns = outlook.GetNamespace("MAPI")
            inbox = ns.GetDefaultFolder(6)  # 6 = olGelen

            yeniler: list[EmailOzet] = []
            for item in inbox.Items:
                try:
                    # Sadece son kontrolden yenileri al
                    alindi = item.ReceivedTime
                    if hasattr(alindi, "replace"):
                        alindi_dt = alindi.replace(tzinfo=None)
                    else:
                        alindi_dt = datetime.now()

                    if alindi_dt <= self._son_kontrol:
                        continue

                    konu = str(item.Subject or "")
                    gonderen = str(item.SenderName or item.SenderEmailAddress or "")
                    govde = str(item.Body or "")[:500]
                    ozet = govde.replace("\r\n", " ").replace("\n", " ")[:150].strip()

                    # Kritik kelime kontrolü
                    kritik = any(
                        k.lower() in (konu + govde).lower()
                        for k in KRITIK_KELIMELER
                    )

                    yeniler.append(EmailOzet(
                        gonderen=gonderen,
                        konu=konu,
                        ozet=ozet,
                        alindi=alindi_dt,
                        kritik=kritik,
                    ))
                except Exception:
                    continue

            self._son_kontrol = datetime.now()
            self._bulunan_emailler.extend(yeniler)
            return yeniler

        except Exception as hata:
            print(f"[Outlook] Kontrol hatası: {hata}")
            return []

    @property
    def son_emailler(self) -> list[EmailOzet]:
        return self._bulunan_emailler[-50:]  # Son 50 e-postayı tut


# ─── Windows Bildirimi ────────────────────────────────────────────────────────

class WindowsBildirim:
    """Windows 10/11 toast bildirimleri gönderir."""

    def __init__(self, uygulama_adi: str = "Dijital Müdür Yardımcısı") -> None:
        self.uygulama_adi = uygulama_adi

    def goster(self, baslik: str, mesaj: str, sure: int = BILDIRIM_SURE) -> bool:
        """Windows toast bildirimi göster. True = başarılı."""
        # Önce winotify dene (modern, Windows 10/11)
        if self._winotify_goster(baslik, mesaj, sure):
            return True
        # Fallback: win10toast
        return self._win10toast_goster(baslik, mesaj, sure)

    def _winotify_goster(self, baslik: str, mesaj: str, sure: int) -> bool:
        try:
            from winotify import Notification, audio
            bildirim = Notification(
                app_id=self.uygulama_adi,
                title=baslik,
                msg=mesaj,
                duration="short" if sure <= 7 else "long",
            )
            bildirim.set_audio(audio.Default, loop=False)
            bildirim.show()
            return True
        except ImportError:
            return False
        except Exception:
            return False

    def _win10toast_goster(self, baslik: str, mesaj: str, sure: int) -> bool:
        try:
            from win10toast import ToastNotifier
            toaster = ToastNotifier()
            toaster.show_toast(
                baslik,
                mesaj,
                duration=sure,
                threaded=True,
            )
            return True
        except ImportError:
            return False
        except Exception:
            return False

    def email_bildirimi_goster(self, email: EmailOzet) -> bool:
        baslik = f"{'🚨 KRİTİK' if email.kritik else '📧 Yeni E-posta'} — {email.zaman_etiketi}"
        mesaj = f"Kimden: {email.gonderen[:40]}\nKonu: {email.konu[:60]}\n{email.ozet[:100]}"
        return self.goster(baslik, mesaj)

    def rapor_bildirimi_goster(self, dosya_adi: str, satir_sayisi: int) -> bool:
        return self.goster(
            "📊 Rapor Hazır",
            f"{dosya_adi}\n{satir_sayisi:,} kayıt oluşturuldu.",
        )

    def kritik_stok_bildirimi(self, urun: str, miktar: int) -> bool:
        return self.goster(
            "🚨 Kritik Stok Uyarısı",
            f"{urun}\nStok: {miktar} adet (kritik seviye!)",
            sure=12,
        )


# ─── Arka Plan Servisi ────────────────────────────────────────────────────────

class ArkaplanServisi:
    """
    Arka planda çalışan ana servis. Thread üzerinde Outlook'u izler.

    Kullanım::

        servis = ArkaplanServisi()
        servis.baslat()   # Thread'i başlat

        # Dışarıdan bildirim gönder:
        servis.bildirim.rapor_bildirimi_goster("SatisDatasi.zip", 1250)

        servis.durdur()
    """

    def __init__(
        self,
        outlook_aktif: bool = True,
        bildirim_callback: Callable[[EmailOzet], None] | None = None,
    ) -> None:
        self.outlook_aktif = outlook_aktif
        self.bildirim_callback = bildirim_callback
        self.bildirim = WindowsBildirim()
        self._calisyor = False
        self._thread: threading.Thread | None = None
        self._outlook = OutlookIzleyici() if outlook_aktif else None

    def baslat(self) -> None:
        """Arka plan thread'ini başlat."""
        if self._calisyor:
            return
        self._calisyor = True
        self._thread = threading.Thread(target=self._dongu, daemon=True, name="ArkaplanServisi")
        self._thread.start()
        print(f"[Servis] Arka plan servisi başlatıldı (Outlook: {'Aktif' if self.outlook_aktif else 'Kapalı'})")

    def durdur(self) -> None:
        """Servisi durdur."""
        self._calisyor = False
        if self._thread:
            self._thread.join(timeout=5)
        print("[Servis] Durduruldu.")

    def _dongu(self) -> None:
        """Ana kontrol döngüsü."""
        while self._calisyor:
            try:
                if self.outlook_aktif and self._outlook:
                    yeni_emailler = self._outlook.yeni_emailleri_kontrol_et()
                    for email in yeni_emailler:
                        self.bildirim.email_bildirimi_goster(email)
                        if self.bildirim_callback:
                            self.bildirim_callback(email)
                        if email.kritik:
                            print(f"[Servis] 🚨 KRİTİK E-POSTA: {email.konu} — {email.gonderen}")
            except Exception as hata:
                print(f"[Servis] Döngü hatası: {hata}")

            # Belirlenen aralıkta bekle
            for _ in range(OUTLOOK_KONTROL_SURESI):
                if not self._calisyor:
                    break
                time.sleep(1)

    @property
    def son_emailler(self) -> list[EmailOzet]:
        return self._outlook.son_emailler if self._outlook else []

    @property
    def calisyor(self) -> bool:
        return self._calisyor


# ─── Singleton ────────────────────────────────────────────────────────────────

_servis_ornegi: ArkaplanServisi | None = None


def servis_al(outlook_aktif: bool = True) -> ArkaplanServisi:
    """Uygulama genelinde tek bir servis örneği döndür."""
    global _servis_ornegi
    if _servis_ornegi is None:
        _servis_ornegi = ArkaplanServisi(outlook_aktif=outlook_aktif)
    return _servis_ornegi
