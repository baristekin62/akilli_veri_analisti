from __future__ import annotations

from datetime import date
from pathlib import Path

import pandas as pd
import plotly.express as px
import streamlit as st

from akilli_veri_analisti.dashboard import SabahOncelikDashboard


st.set_page_config(page_title="Otonom Mikro ERP Analisti", layout="wide")


@st.cache_data
def _dosya_oku(dosya) -> pd.DataFrame:
    ad = dosya.name.lower()
    if ad.endswith(".csv"):
        return pd.read_csv(dosya)
    return pd.read_excel(dosya, engine="openpyxl")


def _ornek_satis_datasi() -> pd.DataFrame:
    return pd.DataFrame(
        {
            "Tarih": pd.date_range("2026-03-01", periods=7, freq="D"),
            "Kategori": ["Stok", "Stok", "Butce", "Satis", "Satis", "Cari", "Fire"],
            "Satis": [1200, 900, 0, 1800, 2100, 0, 250],
            "Stok_Miktari": [8, 3, 0, 14, 22, 0, 1],
            "Hedef": [1500, 1500, 0, 2200, 2200, 0, 100],
            "Butce": [0, 0, 5000, 0, 0, 0, 0],
            "Gerceklesen": [0, 0, 5450, 0, 0, 0, 0],
            "Gecikmis_Bakiye": [0, 0, 0, 0, 0, 7500, 0],
        }
    )


def _sayi_kolonu_sec(SatisDatasi: pd.DataFrame) -> list[str]:
    return list(SatisDatasi.select_dtypes(include="number").columns)


def _kategori_kolonu_sec(SatisDatasi: pd.DataFrame) -> list[str]:
    return list(SatisDatasi.select_dtypes(exclude="number").columns)


st.title("Otonom Mikro ERP Analisti")
st.caption(f"Baris Tekin | Butce ve Stok Muduru | {date.today().isoformat()}")

with st.sidebar:
    st.header("SatisDatasi")
    yuklenen = st.file_uploader("Excel veya CSV", type=["xlsx", "xls", "csv"])
    st.divider()
    st.header("Eksik Bilgi")
    yeni_not = st.text_area("Asistanin ogrenmesi gereken tablo, fonksiyon veya kural")
    if st.button("Notu kaydet") and yeni_not.strip():
        hedef = Path("ogrenme_notlari.txt")
        with hedef.open("a", encoding="utf-8") as dosya:
            dosya.write(f"{date.today().isoformat()} - {yeni_not.strip()}\n")
        st.success(f"Kaydedildi: {hedef}")

if yuklenen:
    SatisDatasi = _dosya_oku(yuklenen)
else:
    SatisDatasi = _ornek_satis_datasi()

oncelikler = SabahOncelikDashboard().uret(SatisDatasi)

st.subheader("Gunluk Stratejik Oncelikler")
kolonlar = st.columns(5)
for kolon, oncelik in zip(kolonlar, oncelikler):
    with kolon:
        st.metric(oncelik.baslik, oncelik.sira)
        st.caption(oncelik.neden)
        st.write(oncelik.aksiyon)

st.divider()

ust1, ust2, ust3, ust4 = st.columns(4)
ust1.metric("SatisDatasi Satir", f"{len(SatisDatasi):,}")
ust2.metric("Kolon", f"{len(SatisDatasi.columns):,}")
ust3.metric("Sayisal Kolon", f"{len(_sayi_kolonu_sec(SatisDatasi)):,}")
ust4.metric("Bugun", date.today().strftime("%d.%m.%Y"))

st.dataframe(SatisDatasi.head(500), use_container_width=True)

sayisal = _sayi_kolonu_sec(SatisDatasi)
kategorik = _kategori_kolonu_sec(SatisDatasi)

if sayisal:
    sol, orta, sag = st.columns(3)
    secili_deger = sol.selectbox("Deger", sayisal)
    secili_kategori = orta.selectbox("Kategori", kategorik) if kategorik else None
    tarih_kolonlari = [kolon for kolon in SatisDatasi.columns if "tarih" in str(kolon).lower()]
    secili_tarih = sag.selectbox("Tarih", tarih_kolonlari) if tarih_kolonlari else None

    grafik1, grafik2, grafik3 = st.columns(3)
    with grafik1:
        if secili_kategori:
            ozet = SatisDatasi.groupby(secili_kategori, dropna=False)[secili_deger].sum().reset_index().head(20)
            st.plotly_chart(px.bar(ozet, x=secili_kategori, y=secili_deger, title="Bar"), use_container_width=True)
    with grafik2:
        if secili_tarih:
            zaman = SatisDatasi[[secili_tarih, secili_deger]].copy()
            zaman[secili_tarih] = pd.to_datetime(zaman[secili_tarih], errors="coerce")
            zaman = zaman.dropna().sort_values(secili_tarih)
            st.plotly_chart(px.line(zaman, x=secili_tarih, y=secili_deger, title="Line"), use_container_width=True)
    with grafik3:
        if secili_kategori:
            pasta = SatisDatasi.groupby(secili_kategori, dropna=False)[secili_deger].sum().reset_index().head(10)
            st.plotly_chart(px.pie(pasta, names=secili_kategori, values=secili_deger, title="Pie"), use_container_width=True)
else:
    st.info("Grafik icin SatisDatasi icinde sayisal kolon bekleniyor.")
