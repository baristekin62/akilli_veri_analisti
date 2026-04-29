from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv

from .asistan import VeriAnalistiAsistani
from .dashboard_app import DashboardOlusturucu
from .config import UygulamaAyarlari
from .data_loader import excel_dosyalarini_paralel_oku
from .powerbi_export import PowerBiPaketOlusturucu


def _asistan_olustur(env: str | None) -> VeriAnalistiAsistani:
    ayarlar = UygulamaAyarlari.ortamdan_oku(env)
    return VeriAnalistiAsistani(ayarlar)


def _sayfa_degeri(deger: str | int) -> str | int:
    if isinstance(deger, str) and deger.isdigit():
        return int(deger)
    return deger


def _env_yukle(args: argparse.Namespace) -> None:
    env = getattr(args, "env", None)
    if env:
        load_dotenv(env)


def komut_dashboard(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    if args.excel:
        asistan.excel_yukle(args.excel)
    print(asistan.sabah_dashboardu(args.tablo))
    return 0


def komut_sor(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    if args.sql_klasoru:
        print(asistan.sql_klasorunden_ogren(args.sql_klasoru))
    yanit = asistan.sorgula_ve_analiz_et(args.soru, limit=args.limit)
    print(yanit)
    return 0


def komut_stream(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    for parca in asistan.stream_cevapla(args.mesaj):
        print(parca, end="", flush=True)
    print()
    return 0


def komut_excel_ozet(args: argparse.Namespace) -> int:
    ayarlar = UygulamaAyarlari.ortamdan_oku(args.env)
    tablolar = excel_dosyalarini_paralel_oku(args.excel, max_workers=ayarlar.performans.excel_max_workers)
    for ad, tablo in tablolar.items():
        print(f"\nTablo: {ad}")
        print(f"Satir: {len(tablo)} | Kolon: {len(tablo.columns)}")
        print("Kolonlar:", ", ".join(map(str, tablo.columns[:20])))
    return 0


def komut_indeks_kur(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    print(asistan.dokuman_indeksi_kur(args.dokuman_klasoru))
    return 0


def komut_ara(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    sonuclar = asistan.dokumanlarda_ara(args.soru, adet=args.adet)
    if not sonuclar:
        print("RAG belleginde sonuc bulunamadi.")
        return 0
    print("\n\n".join(sonuc.satir() for sonuc in sonuclar))
    return 0


def komut_schema(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    print(asistan.sql_klasorunden_ogren(args.sql_klasoru))
    if asistan.schema_mapping:
        print()
        print(asistan.schema_mapping.prompt_ozeti())
        if args.json:
            yol = asistan.schema_mapping.json_yaz(args.json)
            print(f"\nSchema mapping JSON yazildi: {yol}")
    return 0


def komut_raporla(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    plan = asistan.is_plani_olustur(args.istek, dashboard=args.dashboard)
    print(plan.metin())

    if not args.onayla:
        cevap = input("\nBu is planini onayliyor musunuz? (evet/hayir): ").strip().lower()
        if cevap not in {"evet", "e", "yes", "y"}:
            print("Is akisi iptal edildi.")
            return 0

    print()
    print(
        asistan.otonom_rapor_calistir(
            istek=args.istek,
            sql_klasoru=args.sql_klasoru,
            cikti_klasoru=args.cikti_klasoru,
            dashboard=args.dashboard,
            limit=args.limit,
        )
    )
    return 0


def komut_dashboard_web(args: argparse.Namespace) -> int:
    tablo = pd.read_excel(args.excel, sheet_name=_sayfa_degeri(args.sayfa), engine="openpyxl")
    olusturucu = DashboardOlusturucu(args.cikti_klasoru)
    cikti = olusturucu.hazirla(tablo, baslik=args.baslik, port=args.port)
    print(cikti.ozet())
    if args.calistir:
        subprocess.Popen(
            ["streamlit", "run", str(cikti.streamlit_app_yolu), "--server.port", str(args.port)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        print(f"Yerel dashboard: http://localhost:{args.port}")
    return 0


def komut_tahmin(args: argparse.Namespace) -> int:
    asistan = _asistan_olustur(args.env)
    tablo = pd.read_excel(args.excel, sheet_name=_sayfa_degeri(args.sayfa), engine="openpyxl")
    asistan.SatisDatasi["SatisDatasi"] = tablo
    sonuc = asistan.stok_tahmini_yap(
        tablo_adi="SatisDatasi",
        tarih_kolonu=args.tarih_kolonu,
        deger_kolonu=args.deger_kolonu,
        hedef_tarih=args.hedef_tarih,
    )
    print(sonuc.metin())
    return 0


def komut_baris_sql(args: argparse.Namespace) -> int:
    from .baris_asistan import BarisAsistan

    _env_yukle(args)
    query = args.query
    if args.sql_dosyasi:
        query = args.sql_dosyasi.read_text(encoding="utf-8-sig")
    if not query:
        raise ValueError("Calistirilacak SQL icin query veya --sql-dosyasi verilmelidir.")

    asistan = BarisAsistan(
        conn_str=args.conn_str,
        output_path=args.output_path,
        guvenli_mod=not args.guvenli_mod_kapat,
    )
    if args.powerbi_paket:
        print(asistan.sql_calistir_ve_powerbi_paketle(query, paket_adi=args.dosya_adi))
        return 0
    print(asistan.sql_calistir_ve_paketle(query, dosya_adi=args.dosya_adi))
    return 0


def komut_baris_ai(args: argparse.Namespace) -> int:
    from .baris_asistan import BarisAsistan

    _env_yukle(args)
    asistan = BarisAsistan(
        conn_str=args.conn_str,
        output_path=args.output_path,
        model_path=args.model_path,
        sql_klasoru=args.sql_klasoru,
        depofonksiyon_yolu=args.depofonksiyon,
        guvenli_mod=not args.guvenli_mod_kapat,
    )
    print(asistan.dogal_dilden_raporla(args.istek, dosya_adi=args.dosya_adi, max_deneme=args.deneme))
    return 0


def komut_sql_baglanti(args: argparse.Namespace) -> int:
    from .connection_wizard import SqlBaglantiSihirbazi

    sihirbaz = SqlBaglantiSihirbazi()
    profil = sihirbaz.interaktif_profil_iste()
    print("\nBaglanti test ediliyor...")
    sonuc = sihirbaz.test_et(profil)
    print(sonuc.mesaj)

    if not sonuc.basarili or args.kaydetme:
        return 0 if sonuc.basarili else 1

    env_yolu = args.env_yaz
    if env_yolu is None:
        cevap = input("\nBu baglanti bilgileri .env dosyasina yazilsin mi? (evet/hayir): ").strip().lower()
        if cevap not in {"evet", "e", "yes", "y"}:
            return 0
        env_yolu = Path(".env")

    hedef = sihirbaz.env_yaz(profil, env_yolu)
    print(f"Baglanti bilgileri yazildi: {hedef}")
    return 0


def komut_powerbi_paket(args: argparse.Namespace) -> int:
    _env_yukle(args)
    SatisDatasi: pd.DataFrame

    if args.excel:
        SatisDatasi = pd.read_excel(args.excel, sheet_name=_sayfa_degeri(args.sayfa), engine="openpyxl")
    elif args.csv:
        SatisDatasi = pd.read_csv(args.csv)
    else:
        from .baris_asistan import BarisAsistan

        query = args.query
        if args.sql_dosyasi:
            query = args.sql_dosyasi.read_text(encoding="utf-8-sig")
        if not query:
            raise ValueError("Power BI paketi icin --excel, --csv, query veya --sql-dosyasi verilmelidir.")
        asistan = BarisAsistan(conn_str=args.conn_str, output_path=args.cikti_klasoru)
        SatisDatasi = asistan.sql_calistir(query)

    cikti = PowerBiPaketOlusturucu(args.cikti_klasoru).olustur(
        SatisDatasi,
        paket_adi=args.paket_adi,
        zip_uret=not args.zip_yok,
    )
    print(cikti.ozet())
    return 0


def komut_agent(args: argparse.Namespace) -> int:
    from .agentic_mikro_analist import AgenticMikroAnalist

    agent = AgenticMikroAnalist(
        env_yolu=args.env,
        sql_klasoru=args.sql_klasoru,
        dokuman_klasoru=args.dokuman_klasoru,
        depofonksiyon_yolu=args.depofonksiyon,
        output_path=args.output_path,
    )
    ilk_sonuc = agent.calistir(
        args.istek,
        dashboard=args.dashboard,
        powerbi=args.powerbi,
        tahmin=args.tahmin,
        onayli=args.onayla,
    )
    if ilk_sonuc.bilgi_ihtiyaclari or args.onayla:
        print(ilk_sonuc.metin())
        return 0

    print(ilk_sonuc.plan.metin())
    cevap = input("\nBu is planini uygulayayim mi? (evet/hayir): ").strip().lower()
    if cevap not in {"evet", "e", "yes", "y"}:
        print("Is akisi iptal edildi.")
        return 0

    sonuc = agent.calistir(
        args.istek,
        dashboard=args.dashboard,
        powerbi=args.powerbi,
        tahmin=args.tahmin,
        onayli=True,
    )
    print(sonuc.metin())
    return 0


def komut_giris_ekrani(args: argparse.Namespace) -> int:
    app_yolu = Path(__file__).with_name("giris_ekrani.py")
    komut = ["streamlit", "run", str(app_yolu), "--server.port", str(args.port)]
    if args.calistir:
        subprocess.Popen(komut, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print(f"Giris ekrani baslatildi: http://localhost:{args.port}")
    else:
        print("Giris ekranini calistirma komutu:")
        print(" ".join(f'"{parca}"' if " " in parca else parca for parca in komut))
    return 0


def argumanlari_olustur() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Akilli Veri Analisti Asistani")
    ortak = argparse.ArgumentParser(add_help=False)
    ortak.add_argument("--env", default=".env", help="Ortam ayarlari dosyasi")
    alt = parser.add_subparsers(dest="komut", required=True)

    dashboard = alt.add_parser("dashboard", parents=[ortak], help="5 maddelik sabah oncelik listesini uret")
    dashboard.add_argument("--excel", nargs="*", type=Path, help="Opsiyonel Excel dosyalari")
    dashboard.add_argument("--tablo", help="Dashboard icin kullanilacak bellek tablosu")
    dashboard.set_defaults(fonksiyon=komut_dashboard)

    sor = alt.add_parser("sor", parents=[ortak], help="SQL uret, calistir ve sonucu analiz et")
    sor.add_argument("soru", help="Turkce analiz sorusu")
    sor.add_argument("--sql-klasoru", type=Path, help="Basarili SQL orneklerinin bulundugu klasor")
    sor.add_argument("--limit", type=int, default=5000, help="Sorgu satir limiti")
    sor.set_defaults(fonksiyon=komut_sor)

    stream = alt.add_parser("stream", parents=[ortak], help="Yerel Llama modelinden streaming cevap al")
    stream.add_argument("mesaj", help="Asistana gonderilecek mesaj")
    stream.set_defaults(fonksiyon=komut_stream)

    excel = alt.add_parser("excel-ozet", parents=[ortak], help="Excel dosyalarini paralel oku ve ozetle")
    excel.add_argument("excel", nargs="+", type=Path, help="Okunacak Excel dosyalari")
    excel.set_defaults(fonksiyon=komut_excel_ozet)

    indeks = alt.add_parser("indeks-kur", parents=[ortak], help="SQL, Excel ve TXT dokumanlari icin LlamaIndex RAG bellegi kur")
    indeks.add_argument("--dokuman-klasoru", type=Path, required=True, help="148 dokumanin bulundugu yerel klasor")
    indeks.set_defaults(fonksiyon=komut_indeks_kur)

    ara = alt.add_parser("ara", parents=[ortak], help="RAG belleginde dokuman ara")
    ara.add_argument("soru", help="Aranacak Turkce soru")
    ara.add_argument("--adet", type=int, default=5, help="Getirilecek sonuc sayisi")
    ara.set_defaults(fonksiyon=komut_ara)

    schema = alt.add_parser("schema", parents=[ortak], help="Basarili SQL dosyalarindan schema mapping cikar")
    schema.add_argument("--sql-klasoru", type=Path, required=True, help="Basarili SQL orneklerinin bulundugu klasor")
    schema.add_argument("--json", type=Path, help="Schema mapping JSON cikti yolu")
    schema.set_defaults(fonksiyon=komut_schema)

    raporla = alt.add_parser("raporla", parents=[ortak], help="Onayli otonom akis: SQL -> SatisDatasi -> Excel -> Zip -> Dashboard")
    raporla.add_argument("istek", help="Dogal dilde rapor istegi")
    raporla.add_argument("--sql-klasoru", type=Path, help="Basarili SQL orneklerinin bulundugu klasor")
    raporla.add_argument("--cikti-klasoru", type=Path, default=Path("ciktilar"), help="Rapor cikti klasoru")
    raporla.add_argument("--dashboard", action="store_true", help="Streamlit ve Plotly dashboard dosyalari da uret")
    raporla.add_argument("--limit", type=int, default=5000, help="Sorgu satir limiti")
    raporla.add_argument("--onayla", action="store_true", help="Is plani onay sorusunu atla")
    raporla.set_defaults(fonksiyon=komut_raporla)

    web = alt.add_parser("dashboard-web", help="Excel dosyasindan yerel Streamlit/Plotly dashboard hazirla")
    web.add_argument("excel", type=Path, help="Dashboard icin Excel dosyasi")
    web.add_argument("--sayfa", default=0, help="Excel sayfa adi veya indeksi")
    web.add_argument("--cikti-klasoru", type=Path, default=Path("ciktilar"), help="Dashboard cikti klasoru")
    web.add_argument("--baslik", default="SatisDatasi Dashboard", help="Dashboard basligi")
    web.add_argument("--port", type=int, default=8501, help="Streamlit portu")
    web.add_argument("--calistir", action="store_true", help="Streamlit uygulamasini arka planda baslat")
    web.set_defaults(fonksiyon=komut_dashboard_web)

    tahmin = alt.add_parser("tahmin", parents=[ortak], help="Excel SatisDatasi uzerinden basit scikit-learn tahmini yap")
    tahmin.add_argument("excel", type=Path, help="Tahmin icin Excel dosyasi")
    tahmin.add_argument("--sayfa", default=0, help="Excel sayfa adi veya indeksi")
    tahmin.add_argument("--tarih-kolonu", required=True, help="Tarih kolonu")
    tahmin.add_argument("--deger-kolonu", required=True, help="Tahmin edilecek sayisal kolon")
    tahmin.add_argument("--hedef-tarih", required=True, help="Tahmin hedef tarihi, ornek: 2026-03-31")
    tahmin.set_defaults(fonksiyon=komut_tahmin)

    sql_baglanti = alt.add_parser("sql-baglanti", help="SQL baglanti bilgilerini interaktif sor, test et ve istege bagli .env yaz")
    sql_baglanti.add_argument("--env-yaz", type=Path, help="Basarili baglantiyi yazilacak .env yolu")
    sql_baglanti.add_argument("--kaydetme", action="store_true", help="Test basarili olsa bile .env yazma")
    sql_baglanti.set_defaults(fonksiyon=komut_sql_baglanti)

    powerbi = alt.add_parser("powerbi-paket", parents=[ortak], help="Excel, CSV veya SQL sonucundan Power BI uyumlu veri paketi uret")
    powerbi.add_argument("query", nargs="?", help="Opsiyonel SELECT sorgusu")
    powerbi.add_argument("--sql-dosyasi", type=Path, help="SQL sorgu dosyasi")
    powerbi.add_argument("--excel", type=Path, help="Kaynak Excel dosyasi")
    powerbi.add_argument("--csv", type=Path, help="Kaynak CSV dosyasi")
    powerbi.add_argument("--sayfa", default=0, help="Excel sayfa adi veya indeksi")
    powerbi.add_argument("--paket-adi", default="SatisDatasi", help="Power BI paket adi")
    powerbi.add_argument("--cikti-klasoru", type=Path, default=Path("ciktilar"), help="Paket cikti klasoru")
    powerbi.add_argument("--conn-str", help="SQL kaynak icin PyODBC connection string")
    powerbi.add_argument("--zip-yok", action="store_true", help="Zip arsivi uretme")
    powerbi.set_defaults(fonksiyon=komut_powerbi_paket)

    agent = alt.add_parser("agent", parents=[ortak], help="Agentic Mikro ERP analisti: planla, bilgi iste, uygula, isle ve sun")
    agent.add_argument("istek", help="Dogal dilde is talimati")
    agent.add_argument("--sql-klasoru", type=Path, help="Basarili SQL ornekleri klasoru")
    agent.add_argument("--dokuman-klasoru", type=Path, help="148 dokumanin bulundugu RAG klasoru")
    agent.add_argument("--depofonksiyon", type=Path, default=Path("depofonksiyon.txt"), help="Mikro ozel fonksiyon notlari")
    agent.add_argument("--output-path", type=Path, default=Path("C:/Analiz_Raporlari/"), help="Cikti klasoru")
    agent.add_argument("--dashboard", action="store_true", help="Dashboard ciktisi de planla")
    agent.add_argument("--powerbi", action="store_true", help="Power BI paketi de uret")
    agent.add_argument("--tahmin", action="store_true", help="Tahmin adimini plana ekle")
    agent.add_argument("--onayla", action="store_true", help="Plan onayini atlayip uygula")
    agent.set_defaults(fonksiyon=komut_agent)

    giris = alt.add_parser("giris-ekrani", help="Her sabah 5 stratejik oncelik sunan Streamlit giris ekranini hazirla veya calistir")
    giris.add_argument("--port", type=int, default=8501, help="Streamlit portu")
    giris.add_argument("--calistir", action="store_true", help="Giris ekranini arka planda baslat")
    giris.set_defaults(fonksiyon=komut_giris_ekrani)

    baris_sql = alt.add_parser("baris-sql", parents=[ortak], help="BarisAsistan ile pyodbc SQL calistir ve Excel/Zip uret")
    baris_sql.add_argument("query", nargs="?", help="Calistirilacak SELECT sorgusu")
    baris_sql.add_argument("--sql-dosyasi", type=Path, help="Calistirilacak SQL dosyasi")
    baris_sql.add_argument("--dosya-adi", default="SatisDatasi", help="Excel/Zip dosya adi govdesi")
    baris_sql.add_argument("--output-path", type=Path, default=Path("C:/Analiz_Raporlari/"), help="Cikti klasoru")
    baris_sql.add_argument("--conn-str", help="PyODBC connection string")
    baris_sql.add_argument("--powerbi-paket", action="store_true", help="Excel/Zip yerine Power BI uyumlu CSV/Parquet/Excel/schema paketi uret")
    baris_sql.add_argument("--guvenli-mod-kapat", action="store_true", help="SELECT/WITH guvenlik kontrolunu kapat")
    baris_sql.set_defaults(fonksiyon=komut_baris_sql)

    baris_ai = alt.add_parser("baris-ai", parents=[ortak], help="BarisAsistan LLM ile SQL uretsin, calistirsin ve paketlesin")
    baris_ai.add_argument("istek", help="Dogal dilde rapor istegi")
    baris_ai.add_argument("--sql-klasoru", type=Path, help="Basarili SQL ornekleri klasoru")
    baris_ai.add_argument("--depofonksiyon", type=Path, default=Path("depofonksiyon.txt"), help="Mikro ozel fonksiyon notlari")
    baris_ai.add_argument("--model-path", type=Path, help="GGUF model yolu")
    baris_ai.add_argument("--dosya-adi", default="SatisDatasi", help="Excel/Zip dosya adi govdesi")
    baris_ai.add_argument("--output-path", type=Path, default=Path("C:/Analiz_Raporlari/"), help="Cikti klasoru")
    baris_ai.add_argument("--conn-str", help="PyODBC connection string")
    baris_ai.add_argument("--deneme", type=int, default=2, help="SQL hata duzeltme dahil maksimum deneme sayisi")
    baris_ai.add_argument("--guvenli-mod-kapat", action="store_true", help="SELECT/WITH guvenlik kontrolunu kapat")
    baris_ai.set_defaults(fonksiyon=komut_baris_ai)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = argumanlari_olustur()
    args = parser.parse_args(argv)
    try:
        return args.fonksiyon(args)
    except Exception as hata:
        print(f"Hata: {hata}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
