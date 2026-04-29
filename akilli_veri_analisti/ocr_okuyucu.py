from dataclasses import dataclass, field
from pathlib import Path

@dataclass
class OcrSonucu:
    basarili: bool
    ham_metin: str
    bulunan_urunler: list[dict] = field(default_factory=list)
    hata_mesaji: str | None = None

    def ozet(self) -> str:
        if self.basarili:
            return f"OCR Başarılı: {len(self.bulunan_urunler)} ürün bulundu."
        return f"OCR Başarısız: {self.hata_mesaji}"

class OcrOkuyucu:
    """Faturalardan ve taranmış PDF'lerden OCR ile veri çıkaran modül stub'ı."""
    
    def __init__(self):
        pass

    def pdf_oku(self, pdf_yolu: Path | str) -> OcrSonucu:
        return OcrSonucu(
            basarili=False,
            ham_metin="",
            hata_mesaji="OCR modülü henüz tam olarak entegre edilmedi (Geliştirme aşamasında)."
        )

    def gorsel_oku(self, gorsel_yolu: Path | str) -> OcrSonucu:
        return OcrSonucu(
            basarili=False,
            ham_metin="",
            hata_mesaji="OCR modülü henüz tam olarak entegre edilmedi (Geliştirme aşamasında)."
        )
