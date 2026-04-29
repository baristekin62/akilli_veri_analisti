from __future__ import annotations

import textwrap
from dataclasses import dataclass
from pathlib import Path

import pandas as pd


@dataclass(frozen=True)
class DashboardCiktisi:
    veri_yolu: Path
    streamlit_app_yolu: Path
    html_yolu: Path
    komut: str

    def ozet(self) -> str:
        return (
            f"Dashboard dosyalari hazirlandi:\n"
            f"- Veri: {self.veri_yolu}\n"
            f"- Streamlit: {self.streamlit_app_yolu}\n"
            f"- HTML: {self.html_yolu}\n"
            f"Calistirma komutu: {self.komut}"
        )


class DashboardOlusturucu:
    def __init__(self, cikti_klasoru: str | Path) -> None:
        self.cikti_klasoru = Path(cikti_klasoru)
        self.cikti_klasoru.mkdir(parents=True, exist_ok=True)

    def hazirla(self, SatisDatasi: pd.DataFrame, baslik: str = "SatisDatasi Dashboard", port: int = 8501) -> DashboardCiktisi:
        if SatisDatasi.empty:
            raise ValueError("SatisDatasi bos oldugu icin dashboard hazirlanmadi.")

        veri_yolu = self._veriyi_yaz(SatisDatasi)
        html_yolu = self._plotly_html_yaz(SatisDatasi, baslik)
        app_yolu = self._streamlit_app_yaz(veri_yolu, baslik)
        komut = f"streamlit run \"{app_yolu}\" --server.port {port}"
        return DashboardCiktisi(veri_yolu=veri_yolu, streamlit_app_yolu=app_yolu, html_yolu=html_yolu, komut=komut)

    def _veriyi_yaz(self, SatisDatasi: pd.DataFrame) -> Path:
        parquet_yolu = self.cikti_klasoru / "SatisDatasi.parquet"
        try:
            SatisDatasi.to_parquet(parquet_yolu, index=False)
            return parquet_yolu
        except Exception:
            csv_yolu = self.cikti_klasoru / "SatisDatasi.csv"
            SatisDatasi.to_csv(csv_yolu, index=False, encoding="utf-8-sig")
            return csv_yolu

    def _plotly_html_yaz(self, SatisDatasi: pd.DataFrame, baslik: str) -> Path:
        import plotly.express as px

        sayisal = list(SatisDatasi.select_dtypes(include="number").columns)
        html_yolu = self.cikti_klasoru / "SatisDatasi_dashboard.html"
        if sayisal:
            kolon = sayisal[0]
            fig = px.histogram(SatisDatasi, x=kolon, title=f"{baslik} - {kolon} dagilimi")
        else:
            sayim = SatisDatasi.head(50).reset_index()
            fig = px.bar(sayim, x="index", y=sayim.columns[-1], title=f"{baslik} - ilk 50 kayit")
        fig.write_html(html_yolu, include_plotlyjs="cdn")
        return html_yolu

    def _streamlit_app_yaz(self, veri_yolu: Path, baslik: str) -> Path:
        app_yolu = self.cikti_klasoru / "dashboard_app.py"
        app_kodu = f"""
        from pathlib import Path

        import pandas as pd
        import plotly.express as px
        import streamlit as st

        VERI_YOLU = Path(r"{veri_yolu}")

        st.set_page_config(page_title="{baslik}", layout="wide")
        st.title("{baslik}")

        @st.cache_data
        def veri_oku():
            if VERI_YOLU.suffix.lower() == ".parquet":
                return pd.read_parquet(VERI_YOLU)
            return pd.read_csv(VERI_YOLU)

        SatisDatasi = veri_oku()
        st.caption(f"SatisDatasi: {{len(SatisDatasi):,}} satir, {{len(SatisDatasi.columns):,}} kolon")

        sayisal = list(SatisDatasi.select_dtypes(include="number").columns)
        kategorik = list(SatisDatasi.select_dtypes(exclude="number").columns)

        ust1, ust2, ust3 = st.columns(3)
        ust1.metric("Satir", f"{{len(SatisDatasi):,}}")
        ust2.metric("Kolon", f"{{len(SatisDatasi.columns):,}}")
        ust3.metric("Sayisal Kolon", f"{{len(sayisal):,}}")

        st.dataframe(SatisDatasi.head(1000), use_container_width=True)

        if sayisal:
            secili = st.selectbox("Analiz kolonu", sayisal)
            st.plotly_chart(px.histogram(SatisDatasi, x=secili, title=f"{{secili}} dagilimi"), use_container_width=True)
            if kategorik:
                grup = st.selectbox("Grup kolonu", kategorik)
                ozet = SatisDatasi.groupby(grup, dropna=False)[secili].sum().reset_index().sort_values(secili, ascending=False).head(20)
                st.plotly_chart(px.bar(ozet, x=grup, y=secili, title=f"{{grup}} bazinda {{secili}}"), use_container_width=True)
        """
        app_yolu.write_text(textwrap.dedent(app_kodu).strip() + "\n", encoding="utf-8")
        return app_yolu
