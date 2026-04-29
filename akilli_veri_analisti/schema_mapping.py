from __future__ import annotations

import json
import re
from dataclasses import asdict, dataclass
from pathlib import Path

from .data_loader import sql_dosyalarini_oku
from .sql_ogrenici import sql_temizle, tablo_adlarini_bul

TABLO_IFADESI = r"(?:(?:\[[^\]]+\]|[A-Za-z0-9_]+)\.)?(?:\[[^\]]+\]|[A-Za-z0-9_]+)"
FROM_REGEX = re.compile(
    rf"\bfrom\s+(?P<tablo>{TABLO_IFADESI})(?:\s+(?:as\s+)?(?P<alias>[A-Za-z0-9_]+))?",
    re.IGNORECASE,
)
JOIN_REGEX = re.compile(
    rf"\b(?P<tip>inner|left|right|full|cross)?\s*join\s+"
    rf"(?P<tablo>{TABLO_IFADESI})(?:\s+(?:as\s+)?(?P<alias>[A-Za-z0-9_]+))?\s+"
    rf"on\s+(?P<kosul>.*?)(?=\b(?:inner|left|right|full|cross)?\s*join\b|\bwhere\b|\bgroup\s+by\b|\border\s+by\b|$)",
    re.IGNORECASE | re.DOTALL,
)


@dataclass(frozen=True)
class SchemaIliskisi:
    sol_tablo: str
    sag_tablo: str
    join_tipi: str
    kosul: str
    kaynak_dosya: str

    def prompt_satiri(self) -> str:
        return f"{self.join_tipi} JOIN: {self.sol_tablo} -> {self.sag_tablo} ON {self.kosul}"


@dataclass
class SchemaMapping:
    tablolar: dict[str, int]
    iliskiler: list[SchemaIliskisi]

    def prompt_ozeti(self, maksimum_iliskiler: int = 40) -> str:
        tablo_ozeti = ", ".join(f"{ad}({adet})" for ad, adet in sorted(self.tablolar.items()))
        iliski_ozeti = "\n".join(f"- {iliski.prompt_satiri()}" for iliski in self.iliskiler[:maksimum_iliskiler])
        if not iliski_ozeti:
            iliski_ozeti = "- Henuz JOIN iliskisi bulunamadi."
        return (
            "Mikro ERP schema mapping ozeti:\n"
            f"Tablolar: {tablo_ozeti or 'tablo bulunamadi'}\n"
            f"Guvenilir iliskiler:\n{iliski_ozeti}"
        )

    def json_yaz(self, yol: str | Path) -> Path:
        hedef = Path(yol)
        hedef.parent.mkdir(parents=True, exist_ok=True)
        veri = {
            "tablolar": self.tablolar,
            "iliskiler": [asdict(iliski) for iliski in self.iliskiler],
        }
        hedef.write_text(json.dumps(veri, ensure_ascii=False, indent=2), encoding="utf-8")
        return hedef

    @classmethod
    def json_oku(cls, yol: str | Path) -> "SchemaMapping":
        veri = json.loads(Path(yol).read_text(encoding="utf-8"))
        return cls(
            tablolar={str(k): int(v) for k, v in veri.get("tablolar", {}).items()},
            iliskiler=[SchemaIliskisi(**iliski) for iliski in veri.get("iliskiler", [])],
        )


class SchemaMappingOlusturucu:
    def klasorden_olustur(self, sql_klasoru: str | Path) -> SchemaMapping:
        tablolar: dict[str, int] = {}
        iliskiler: list[SchemaIliskisi] = []

        for dosya, sql in sql_dosyalarini_oku(sql_klasoru).items():
            temiz_sql = sql_temizle(sql)
            for tablo in tablo_adlarini_bul(temiz_sql):
                tablolar[tablo] = tablolar.get(tablo, 0) + 1
            iliskiler.extend(self._iliskileri_bul(temiz_sql, dosya))

        benzersiz: dict[tuple[str, str, str], SchemaIliskisi] = {}
        for iliski in iliskiler:
            anahtar = (iliski.sol_tablo, iliski.sag_tablo, iliski.kosul)
            benzersiz.setdefault(anahtar, iliski)

        return SchemaMapping(tablolar=tablolar, iliskiler=list(benzersiz.values()))

    def _iliskileri_bul(self, sql: str, dosya: Path) -> list[SchemaIliskisi]:
        alias_haritasi: dict[str, str] = {}
        onceki_tablo = ""

        from_eslesme = FROM_REGEX.search(sql)
        if from_eslesme:
            onceki_tablo = from_eslesme.group("tablo")
            alias = from_eslesme.group("alias")
            if alias:
                alias_haritasi[alias] = onceki_tablo

        iliskiler: list[SchemaIliskisi] = []
        for eslesme in JOIN_REGEX.finditer(sql):
            sag_tablo = eslesme.group("tablo")
            alias = eslesme.group("alias")

            kosul = " ".join(eslesme.group("kosul").split())
            sol_tablo = self._sol_tabloyu_bul(kosul, alias_haritasi, onceki_tablo)
            join_tipi = (eslesme.group("tip") or "INNER").upper()
            iliskiler.append(
                SchemaIliskisi(
                    sol_tablo=sol_tablo or onceki_tablo or "BILINMEYEN",
                    sag_tablo=sag_tablo,
                    join_tipi=join_tipi,
                    kosul=kosul,
                    kaynak_dosya=dosya.name,
                )
            )
            if alias:
                alias_haritasi[alias] = sag_tablo
            onceki_tablo = sag_tablo

        return iliskiler

    @staticmethod
    def _sol_tabloyu_bul(kosul: str, alias_haritasi: dict[str, str], varsayilan: str) -> str:
        aliaslar = re.findall(r"\b([A-Za-z0-9_]+)\.", kosul)
        for alias in aliaslar:
            if alias in alias_haritasi:
                return alias_haritasi[alias]
        return varsayilan
