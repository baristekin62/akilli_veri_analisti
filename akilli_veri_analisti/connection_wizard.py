from __future__ import annotations

import getpass
from dataclasses import dataclass
from pathlib import Path

import pyodbc


@dataclass(frozen=True)
class SqlBaglantiProfili:
    driver: str
    server: str
    database: str
    trusted_connection: bool
    user: str | None = None
    password: str | None = None
    trust_server_certificate: bool = True

    def pyodbc_conn_str(self) -> str:
        parcalar = [
            f"DRIVER={{{self.driver}}}",
            f"SERVER={self.server}",
            f"DATABASE={self.database}",
        ]
        if self.trusted_connection:
            parcalar.append("Trusted_Connection=yes")
        else:
            parcalar.extend([f"UID={self.user or ''}", f"PWD={self.password or ''}"])
        if self.trust_server_certificate:
            parcalar.append("TrustServerCertificate=yes")
        return ";".join(parcalar) + ";"

    def env_degerleri(self) -> dict[str, str]:
        return {
            "MIKRO_SQL_DRIVER": self.driver,
            "MIKRO_SQL_SERVER": self.server,
            "MIKRO_SQL_DATABASE": self.database,
            "MIKRO_SQL_USER": self.user or "",
            "MIKRO_SQL_PASSWORD": self.password or "",
            "MIKRO_SQL_TRUSTED_CONNECTION": "true" if self.trusted_connection else "false",
            "MIKRO_SQL_TRUST_SERVER_CERTIFICATE": "true" if self.trust_server_certificate else "false",
            "BARIS_CONN_STR": self.pyodbc_conn_str(),
        }


@dataclass(frozen=True)
class BaglantiTestSonucu:
    basarili: bool
    mesaj: str


class SqlBaglantiSihirbazi:
    def interaktif_profil_iste(self) -> SqlBaglantiProfili:
        suruculer = pyodbc.drivers()
        varsayilan_driver = self._varsayilan_driver(suruculer)

        print("SQL Baglanti Sihirbazi")
        print("----------------------")
        if suruculer:
            print("Bulunan ODBC suruculeri: " + ", ".join(suruculer))

        driver = self._sor("ODBC driver", varsayilan_driver)
        server = self._sor("SQL Server adi/adresi", "localhost")
        database = self._sor("Veritabani adi", "MikroDB_V16")
        auth = self._sor("Windows kimlik dogrulama kullanilsin mi? (evet/hayir)", "evet").lower()
        trusted = auth in {"evet", "e", "yes", "y", "true", "1"}

        user = None
        password = None
        if not trusted:
            user = self._sor("SQL kullanici adi", "")
            password = getpass.getpass("SQL sifresi: ")

        cert = self._sor("TrustServerCertificate aktif olsun mu? (evet/hayir)", "evet").lower()
        trust_cert = cert in {"evet", "e", "yes", "y", "true", "1"}

        return SqlBaglantiProfili(
            driver=driver,
            server=server,
            database=database,
            trusted_connection=trusted,
            user=user,
            password=password,
            trust_server_certificate=trust_cert,
        )

    def test_et(self, profil: SqlBaglantiProfili) -> BaglantiTestSonucu:
        try:
            with pyodbc.connect(profil.pyodbc_conn_str(), timeout=8) as conn:
                cursor = conn.cursor()
                cursor.execute("SELECT DB_NAME() AS Veritabani, @@SERVERNAME AS Sunucu")
                satir = cursor.fetchone()
            return BaglantiTestSonucu(
                basarili=True,
                mesaj=f"Baglanti basarili. Veritabani: {satir.Veritabani} | Sunucu: {satir.Sunucu}",
            )
        except Exception as hata:
            return BaglantiTestSonucu(basarili=False, mesaj=f"Baglanti testi basarisiz: {hata}")

    def env_yaz(self, profil: SqlBaglantiProfili, env_yolu: str | Path = ".env") -> Path:
        hedef = Path(env_yolu)
        mevcut_satirlar = hedef.read_text(encoding="utf-8").splitlines() if hedef.exists() else []
        yeni_degerler = profil.env_degerleri()
        gorulen: set[str] = set()
        sonuc_satirlari: list[str] = []

        for satir in mevcut_satirlar:
            if "=" not in satir or satir.strip().startswith("#"):
                sonuc_satirlari.append(satir)
                continue
            anahtar = satir.split("=", 1)[0].strip()
            if anahtar in yeni_degerler:
                sonuc_satirlari.append(f"{anahtar}={yeni_degerler[anahtar]}")
                gorulen.add(anahtar)
            else:
                sonuc_satirlari.append(satir)

        eksikler = [anahtar for anahtar in yeni_degerler if anahtar not in gorulen]
        if eksikler and sonuc_satirlari and sonuc_satirlari[-1].strip():
            sonuc_satirlari.append("")
        for anahtar in eksikler:
            sonuc_satirlari.append(f"{anahtar}={yeni_degerler[anahtar]}")

        hedef.write_text("\n".join(sonuc_satirlari).rstrip() + "\n", encoding="utf-8")
        return hedef

    @staticmethod
    def _sor(soru: str, varsayilan: str) -> str:
        ek = f" [{varsayilan}]" if varsayilan else ""
        yanit = input(f"{soru}{ek}: ").strip()
        return yanit or varsayilan

    @staticmethod
    def _varsayilan_driver(suruculer: list[str]) -> str:
        tercih_sirasi = [
            "ODBC Driver 18 for SQL Server",
            "ODBC Driver 17 for SQL Server",
            "SQL Server",
        ]
        for tercih in tercih_sirasi:
            if tercih in suruculer:
                return tercih
        return suruculer[-1] if suruculer else "SQL Server"
