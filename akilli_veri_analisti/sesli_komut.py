"""
sesli_komut.py — Speech-to-Text ile Sesli Sorgu Modülü

Mikrofon girişini alır, faster-whisper ile Türkçe metne çevirir
ve BarisAsistan üzerinden SQL sorgusu tetikler.

Kurulum:
    pip install faster-whisper sounddevice soundfile
"""
from __future__ import annotations

import os
import tempfile
from pathlib import Path


# ─── Yapılandırma ─────────────────────────────────────────────────────────────

STT_MOTORU = os.getenv("STT_MOTORU", "faster-whisper")
WHISPER_MODEL = os.getenv("WHISPER_MODEL", "small")
MIKROFON_SURE = int(os.getenv("MIKROFON_SURE", "5"))


# ─── Sonuç ────────────────────────────────────────────────────────────────────

class SesliKomutSonucu:
    def __init__(self, metin: str, sure: float = 0.0, basarili: bool = True, hata: str = ""):
        self.metin = metin
        self.sure = sure
        self.basarili = basarili
        self.hata = hata

    def __str__(self) -> str:
        if not self.basarili:
            return f"❌ STT Hatası: {self.hata}"
        return f"🎙️ Algılanan ({self.sure:.1f}s): \"{self.metin}\""


# ─── Ana Sınıf ────────────────────────────────────────────────────────────────

class SesliKomut:
    """
    Mikrofon veya ses dosyasından Türkçe konuşmayı metne çevirir.

    Kullanım::

        stt = SesliKomut()
        sonuc = stt.mikrofon_dinle(sure=5)
        print(sonuc)  # "Mart ayı fire raporunu hazırla"

        # Asistana ilet
        yanit = stt.komut_calistir(sonuc.metin, asistan)
    """

    def __init__(self, model_boyutu: str | None = None) -> None:
        self.model_boyutu = model_boyutu or WHISPER_MODEL
        self._model = None  # Lazy init

    # ── Model Yükleme ───────────────────────────────────────────────────────

    def _whisper_yukle(self):
        if self._model is None:
            try:
                from faster_whisper import WhisperModel
                print(f"[STT] Whisper '{self.model_boyutu}' modeli yükleniyor...")
                self._model = WhisperModel(
                    self.model_boyutu,
                    device="cpu",
                    compute_type="int8",
                )
                print("[STT] Whisper hazır.")
            except ImportError:
                raise RuntimeError(
                    "faster-whisper kurulu değil.\n"
                    "Kurmak için: pip install faster-whisper"
                )
        return self._model

    # ── Mikrofon Kaydı ──────────────────────────────────────────────────────

    def mikrofon_kaydet(self, sure: int | None = None) -> Path:
        """Mikrofondan ses kaydeder ve geçici WAV dosyası döndürür."""
        sure = sure or MIKROFON_SURE
        try:
            import sounddevice as sd
            import soundfile as sf
        except ImportError:
            raise RuntimeError(
                "sounddevice / soundfile kurulu değil.\n"
                "Kurmak için: pip install sounddevice soundfile"
            )

        ornekleme_hizi = 16000
        print(f"\n🎙️  Dinliyorum... ({sure} saniye konuşun)")
        print("   ▶ Şimdi konuşabilirsiniz")

        kayit = sd.rec(
            int(sure * ornekleme_hizi),
            samplerate=ornekleme_hizi,
            channels=1,
            dtype="float32",
        )
        sd.wait()
        print("   ⏹ Kayıt tamamlandı.\n")

        tmp = tempfile.NamedTemporaryFile(suffix=".wav", delete=False)
        sf.write(tmp.name, kayit, ornekleme_hizi)
        return Path(tmp.name)

    # ── Transkripsiyon ──────────────────────────────────────────────────────

    def dosyadan_cevir(self, ses_dosyasi: str | Path) -> SesliKomutSonucu:
        """Ses dosyasını (WAV/MP3/M4A) Türkçe metne çevir."""
        ses_dosyasi = Path(ses_dosyasi)
        if not ses_dosyasi.exists():
            return SesliKomutSonucu("", basarili=False, hata=f"Dosya bulunamadı: {ses_dosyasi}")

        try:
            model = self._whisper_yukle()
            segmentler, bilgi = model.transcribe(
                str(ses_dosyasi),
                language="tr",
                beam_size=5,
                vad_filter=True,  # Sessizlikleri filtrele
                vad_parameters={"min_silence_duration_ms": 300},
            )
            metin_parcalari = [seg.text.strip() for seg in segmentler]
            tam_metin = " ".join(metin_parcalari).strip()
            return SesliKomutSonucu(
                metin=tam_metin,
                sure=bilgi.duration,
                basarili=True,
            )
        except Exception as hata:
            return SesliKomutSonucu("", basarili=False, hata=str(hata))

    # ── Komple Akış ─────────────────────────────────────────────────────────

    def mikrofon_dinle(self, sure: int | None = None) -> SesliKomutSonucu:
        """Mikrofonu aç → kaydet → transkribe et → sonucu döndür."""
        sure = sure or MIKROFON_SURE
        try:
            gecici_dosya = self.mikrofon_kaydet(sure=sure)
            sonuc = self.dosyadan_cevir(gecici_dosya)
        finally:
            try:
                gecici_dosya.unlink(missing_ok=True)  # Geçici dosyayı sil
            except Exception:
                pass
        return sonuc

    def komut_calistir(self, metin: str, asistan) -> str:
        """
        Transkripsion metnini asistana ilet ve yanıtı döndür.

        Args:
            metin:    Whisper'dan gelen metin
            asistan:  BarisAsistan veya VeriAnalistiAsistani örneği
        """
        if not metin.strip():
            return "⚠️ Metin boş — tekrar deneyin."

        print(f"[STT→Asistan] İstek: {metin}")
        try:
            # dogal_dilden_raporla varsa kullan, yoksa genel sorgula
            if hasattr(asistan, "dogal_dilden_raporla"):
                return asistan.dogal_dilden_raporla(metin)
            elif hasattr(asistan, "sorgula_ve_analiz_et"):
                return asistan.sorgula_ve_analiz_et(metin)
            else:
                return f"⚠️ Asistan türü desteklenmiyor: {type(asistan).__name__}"
        except Exception as hata:
            return f"❌ Asistan hatası: {hata}"

    def sesli_dinle_ve_calistir(self, asistan, sure: int | None = None) -> str:
        """Tek komutla: Mikrofon → STT → Asistan → Yanıt."""
        sonuc = self.mikrofon_dinle(sure=sure)
        print(sonuc)
        if not sonuc.basarili or not sonuc.metin:
            return str(sonuc)
        return self.komut_calistir(sonuc.metin, asistan)

    # ── Yardımcı ────────────────────────────────────────────────────────────

    def mikrofon_listele(self) -> list[dict]:
        """Kullanılabilir mikrofon listesini döndür."""
        try:
            import sounddevice as sd
            cihazlar = sd.query_devices()
            mikrofon_listesi = []
            for i, cihaz in enumerate(cihazlar):
                if cihaz["max_input_channels"] > 0:
                    mikrofon_listesi.append({"index": i, "ad": cihaz["name"]})
            return mikrofon_listesi
        except Exception:
            return []

    def durum_yazdir(self) -> None:
        """STT yapılandırma durumunu göster."""
        print("\n" + "═" * 50)
        print("  🎙️  Sesli Komut Sistemi Durumu")
        print("═" * 50)
        print(f"  Motor       : faster-whisper")
        print(f"  Model       : {self.model_boyutu} (~150-300MB)")
        print(f"  Dil         : Türkçe")
        print(f"  Süre        : {MIKROFON_SURE} saniye (MIKROFON_SURE)")
        mikrofonlar = self.mikrofon_listele()
        if mikrofonlar:
            print(f"  Mikrofonlar : {len(mikrofonlar)} adet algılandı")
            for m in mikrofonlar[:3]:
                print(f"    [{m['index']}] {m['ad']}")
        else:
            print("  Mikrofonlar : sounddevice kurulu değil veya mikrofon yok")
        print("═" * 50 + "\n")
