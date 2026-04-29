"""Ana Streamlit arayuzu - Sohbet, Ayarlar, Ogrenme, OCR, Senaryo, Loglar."""
from __future__ import annotations
import os, sys
from pathlib import Path

_PROJE_KOK = Path(__file__).resolve().parent.parent
if str(_PROJE_KOK) not in sys.path:
    sys.path.insert(0, str(_PROJE_KOK))

import streamlit as st

st.set_page_config(
    page_title="Dijital Mudur Yardimcisi",
    page_icon="brain",
    layout="wide",
    initial_sidebar_state="expanded",
)

st.markdown("""
<style>
@import url('https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap');
* { font-family: 'Inter', sans-serif; }
.stApp { background: linear-gradient(135deg, #0a0f1e 0%, #0d1b2a 50%, #111827 100%) !important; }
section[data-testid="stSidebar"] {
    background: linear-gradient(180deg,#0d1b2a,#111827) !important;
    border-right: 1px solid #1e3a5f !important;
}
.chat-user {
    background: linear-gradient(135deg,#1e3a5f,#1a2d4a);
    border-radius: 16px 16px 4px 16px;
    padding: 14px 18px; margin: 8px 0;
    color: #e2e8f0; border-left: 3px solid #3b82f6;
}
.chat-ai {
    background: linear-gradient(135deg,#0f2d1f,#0d2418);
    border-radius: 16px 16px 16px 4px;
    padding: 14px 18px; margin: 8px 0;
    color: #d1fae5; border-left: 3px solid #10b981;
}
.metric-box {
    background: rgba(255,255,255,0.04);
    border: 1px solid rgba(59,130,246,0.3);
    border-radius: 12px; padding: 20px; text-align: center;
}
.sec-header {
    color: #60a5fa; font-size: 1rem; font-weight: 600;
    margin: 16px 0 8px; padding-bottom: 6px;
    border-bottom: 1px solid #1e3a5f;
}
div[data-testid="stMarkdownContainer"] h1 {
    background: linear-gradient(90deg, #60a5fa, #a78bfa);
    -webkit-background-clip: text; -webkit-text-fill-color: transparent;
}
.stButton > button {
    background: linear-gradient(135deg,#1e3a5f,#1a2d4a) !important;
    color: #e2e8f0 !important; border: 1px solid #3b82f6 !important;
    border-radius: 8px !important; font-weight: 500 !important;
}
.stButton > button:hover {
    background: linear-gradient(135deg,#3b82f6,#2563eb) !important;
    color: white !important;
}
.stTextInput > div > div > input, .stSelectbox > div > div {
    background: rgba(255,255,255,0.05) !important;
    color: #e2e8f0 !important; border-color: #1e3a5f !important;
}
.stAlert { border-radius: 10px !important; }
</style>
""", unsafe_allow_html=True)

# Session state
import json

SOHBET_YOLU = Path("sohbetler.json")

def sohbetleri_oku():
    if SOHBET_YOLU.exists():
        try:
            return json.loads(SOHBET_YOLU.read_text("utf-8"))
        except:
            pass
    return {"Varsayilan Sohbet": []}

def sohbetleri_kaydet(sohbetler):
    SOHBET_YOLU.write_text(json.dumps(sohbetler, ensure_ascii=False, indent=2), "utf-8")

if "sohbetler" not in st.session_state:
    st.session_state.sohbetler = sohbetleri_oku()
if "aktif_sohbet" not in st.session_state:
    st.session_state.aktif_sohbet = list(st.session_state.sohbetler.keys())[0] if st.session_state.sohbetler else "Varsayilan Sohbet"
if "arka_plan_gorevi" not in st.session_state:
    st.session_state.arka_plan_gorevi = None
if "durum_loglari" not in st.session_state:
    st.session_state.durum_loglari = []
if "executor" not in st.session_state:
    from concurrent.futures import ThreadPoolExecutor
    st.session_state.executor = ThreadPoolExecutor(max_workers=1)

for key, val in [("asistan", None), ("servis", None)]:
    if key not in st.session_state:
        st.session_state[key] = val

# ── Sidebar ──────────────────────────────────────────────────────────────────
with st.sidebar:
    st.markdown("## Dijital Mudur Yrd.")
    st.markdown("*Baris Tekin — Butce & Stok*")
    st.divider()
    sayfa = st.radio(
        "Sayfa secin",
        ["Sohbet", "Ayarlar", "Ogrenme", "OCR", "Senaryo", "Loglar"],
        format_func=lambda x: {
            "Sohbet": "💬 Sohbet",
            "Ayarlar": "⚙️ Ayarlar",
            "Ogrenme": "📚 Öğrenme",
            "OCR": "🔍 OCR",
            "Senaryo": "📊 Senaryo",
            "Loglar": "📋 Loglar",
        }[x],
    )
    st.divider()
    servis_aktif = st.session_state.servis and st.session_state.servis.calisyor
    if servis_aktif:
        st.success("🟢 Arka plan servisi aktif")
    else:
        st.error("🔴 Arka plan kapalı")
        if st.button("Servisi Baslt", key="btn_servis_baslat"):
            try:
                from akilli_veri_analisti.background_servis import servis_al
                s = servis_al(outlook_aktif=True)
                s.baslat()
                st.session_state.servis = s
                st.rerun()
            except Exception as e:
                st.warning(f"Outlook kurulu degil: {e}")

    if sayfa == "Sohbet":
        st.divider()
        st.markdown("### 🗂️ Gecmis Sohbetler")
        for ad in list(st.session_state.sohbetler.keys()):
            col1, col2 = st.columns([8, 2])
            with col1:
                if st.button(f"💬 {ad}", key=f"btn_sohbet_{ad}", use_container_width=True):
                    st.session_state.aktif_sohbet = ad
                    st.rerun()
            with col2:
                if st.button("❌", key=f"btn_del_{ad}"):
                    del st.session_state.sohbetler[ad]
                    if st.session_state.aktif_sohbet == ad:
                        st.session_state.aktif_sohbet = list(st.session_state.sohbetler.keys())[0] if st.session_state.sohbetler else None
                    sohbetleri_kaydet(st.session_state.sohbetler)
                    st.rerun()
        if st.button("➕ Yeni Sohbet", use_container_width=True):
            import time
            yeni_ad = f"Sohbet {int(time.time() * 1000) % 100000}"
            st.session_state.sohbetler[yeni_ad] = []
            st.session_state.aktif_sohbet = yeni_ad
            sohbetleri_kaydet(st.session_state.sohbetler)
            st.rerun()

# ═══ SOHBET ════════════════════════════════════════════════════════════════
if sayfa == "Sohbet":
    if not st.session_state.aktif_sohbet:
        st.info("Lutfen sol menuden 'Yeni Sohbet' baslatin.")
    else:
        st.markdown(f"# 💬 {st.session_state.aktif_sohbet}")
        st.caption("Dogal dilde soru sorun, SQL uretsin, rapor olustursin.")

    mesajlar = st.session_state.sohbetler.get(st.session_state.aktif_sohbet, [])

    for msg in mesajlar:
        cls = "chat-user" if msg["rol"] == "kullanici" else "chat-ai"
        ikon = "👤" if msg["rol"] == "kullanici" else "🧠"
        st.markdown(f'<div class="{cls}">{ikon} {msg["icerik"]}</div>', unsafe_allow_html=True)

    # Arka plan islemi kontrolu
    if st.session_state.arka_plan_gorevi is not None:
        gorev = st.session_state.arka_plan_gorevi
        if gorev["future"].done():
            try:
                yeni_asistan, yanit = gorev["future"].result()
                st.session_state.asistan = yeni_asistan
            except Exception as e:
                yanit = f"Hata olustu: {e}"
            
            hedef = gorev["hedef"]
            if hedef in st.session_state.sohbetler:
                st.session_state.sohbetler[hedef].append({"rol": "ai", "icerik": yanit})
                sohbetleri_kaydet(st.session_state.sohbetler)
            st.session_state.arka_plan_gorevi = None
            st.session_state.durum_loglari = []
            st.rerun()
        else:
            st.info("⏳ Asistan dusunuyor ve arka planda islem yapiyor... (Bu sirada baska sayfalara gecebilirsiniz)")
            if st.session_state.durum_loglari:
                with st.expander("🔍 Geliştirici Günlüğü (Canlı Düşünce Adımları)", expanded=True):
                    for log in st.session_state.durum_loglari:
                        st.markdown(f"- {log}")
            import time
            time.sleep(2)
            st.rerun()

    col_in, col_mic, col_clr = st.columns([8, 1, 1])
    with col_clr:
        if st.button("🗑️", key="btn_temizle", help="Sohbeti temizle"):
            st.session_state.sohbetler[st.session_state.aktif_sohbet] = []
            sohbetleri_kaydet(st.session_state.sohbetler)
            st.rerun()
    with col_mic:
        sesli_btn = st.button("🎙️", key="btn_sesli", help="Sesli komut")

    soru = st.chat_input("Baris Bey, ne yapmami istersiniz?")

    if sesli_btn:
        with st.spinner("Dinliyorum (5sn)..."):
            try:
                from akilli_veri_analisti.sesli_komut import SesliKomut
                stt = SesliKomut()
                sonuc = stt.mikrofon_dinle()
                if sonuc.basarili and sonuc.metin:
                    soru = sonuc.metin
                    st.info(f"Algilandi: {soru}")
                else:
                    st.warning(str(sonuc))
            except Exception as e:
                st.error(f"STT: {e}")

    if soru:
        mesajlar.append({"rol": "kullanici", "icerik": soru})
        
        # İlk mesaj ise sohbet adını otomatik güncelle
        if st.session_state.aktif_sohbet.startswith("Sohbet ") and len(mesajlar) == 1:
            yeni_isim = soru[:30] + ("..." if len(soru) > 30 else "")
            orijinal_yeni_isim = yeni_isim
            sayac = 1
            while yeni_isim in st.session_state.sohbetler:
                yeni_isim = f"{orijinal_yeni_isim} ({sayac})"
                sayac += 1
            
            # Sözlükte eski ismi silip yeni ismi aynı sıraya koyalım
            eski_isim = st.session_state.aktif_sohbet
            yeni_sohbetler = {}
            for k, v in st.session_state.sohbetler.items():
                if k == eski_isim:
                    yeni_sohbetler[yeni_isim] = v
                else:
                    yeni_sohbetler[k] = v
            st.session_state.sohbetler = yeni_sohbetler
            st.session_state.aktif_sohbet = yeni_isim

        st.session_state.sohbetler[st.session_state.aktif_sohbet] = mesajlar
        sohbetleri_kaydet(st.session_state.sohbetler)
        
        def asistan_worker(mevcut_asistan, istek: str, log_listesi: list):
            def logger(mesaj):
                log_listesi.append(mesaj)
                
            from dotenv import load_dotenv
            load_dotenv(override=True)
            
            if mevcut_asistan is None:
                from akilli_veri_analisti.baris_asistan import BarisAsistan
                mevcut_asistan = BarisAsistan(sql_klasoru="sql_ornekleri")
            
            from akilli_veri_analisti.ai_motoru import motor_olustur
            mevcut_asistan.llm = motor_olustur()
            
            return mevcut_asistan, mevcut_asistan.dogal_dilden_raporla(istek, log_callback=logger)
            
        st.session_state.durum_loglari = []
        st.session_state.arka_plan_gorevi = {
            "future": st.session_state.executor.submit(asistan_worker, st.session_state.asistan, soru, st.session_state.durum_loglari),
            "hedef": st.session_state.aktif_sohbet
        }
        st.rerun()

# ═══ AYARLAR ═══════════════════════════════════════════════════════════════
elif sayfa == "Ayarlar":
    st.markdown("# ⚙️ Ayarlar")
    env_yolu = Path(".env")

    def env_oku():
        vals = {}
        if env_yolu.exists():
            for satir in env_yolu.read_text(encoding="utf-8").splitlines():
                if "=" in satir and not satir.startswith("#"):
                    k, _, v = satir.partition("=")
                    vals[k.strip()] = v.strip()
        return vals

    def env_kaydet(vals):
        import os
        env_yolu.write_text(
            "\n".join(f"{k}={v}" for k, v in vals.items()), encoding="utf-8"
        )
        os.environ.update(vals)

    env = env_oku()

    # ── SQL ──────────────────────────────────────────────────────────────────
    with st.expander("🗄️ SQL Server Baglantisi", expanded=True):
        c1, c2 = st.columns(2)
        with c1:
            server = st.text_input("Server", env.get("MIKRO_SQL_SERVER",""), key="inp_server")
            db = st.text_input("Veritabani", env.get("MIKRO_SQL_DATABASE","MikroDB_V16"), key="inp_db")
        with c2:
            user = st.text_input("Kullanici", env.get("MIKRO_SQL_USER",""), key="inp_user")
            pwd = st.text_input("Sifre", env.get("MIKRO_SQL_PASSWORD",""), type="password", key="inp_pwd")
        trusted = st.checkbox("Windows Authentication (Trusted Connection)", value=env.get("MIKRO_SQL_TRUSTED_CONNECTION","false").lower()=="true")

        ct, cs = st.columns(2)
        with ct:
            if st.button("🔌 Baglanti Test", key="btn_sql_test"):
                with st.spinner("Test..."):
                    try:
                        import pyodbc
                        if trusted:
                            cs_str = f"DRIVER={{SQL Server}};SERVER={server};DATABASE={db};Trusted_Connection=yes;TrustServerCertificate=yes;"
                        else:
                            cs_str = f"DRIVER={{SQL Server}};SERVER={server};DATABASE={db};UID={user};PWD={pwd};TrustServerCertificate=yes;"
                        c = pyodbc.connect(cs_str, timeout=5)
                        c.close()
                        st.success("✅ Baglanti basarili!")
                    except Exception as e:
                        st.error(f"❌ {e}")
        with cs:
            if st.button("💾 SQL Kaydet", key="btn_sql_kaydet"):
                env.update({
                    "MIKRO_SQL_SERVER": server, "MIKRO_SQL_DATABASE": db,
                    "MIKRO_SQL_USER": user, "MIKRO_SQL_PASSWORD": pwd,
                    "MIKRO_SQL_TRUSTED_CONNECTION": str(trusted).lower(),
                })
                env_kaydet(env)
                st.success("Kaydedildi!")

    # ── AI API ───────────────────────────────────────────────────────────────
    with st.expander("🤖 AI API Baglantisi"):
        backends = ["local", "openai", "anthropic", "ollama", "gemini"]
        ai_backend = st.selectbox("AI Motoru", backends,
            index=backends.index(env.get("AI_BACKEND","local")), key="sel_backend")

        if ai_backend == "openai":
            ak = st.text_input("OpenAI API Key", env.get("OPENAI_API_KEY",""), type="password", key="inp_oai_key")
            om = st.text_input("Model", env.get("OPENAI_MODEL","gpt-4o"), key="inp_oai_model")
            if st.button("💾 Kaydet", key="btn_oai_save"):
                env.update({"AI_BACKEND":"openai","OPENAI_API_KEY":ak,"OPENAI_MODEL":om})
                env_kaydet(env)
                st.session_state.asistan = None
                st.success("Kaydedildi!")
        elif ai_backend == "anthropic":
            ak = st.text_input("Anthropic API Key", env.get("ANTHROPIC_API_KEY",""), type="password", key="inp_ant_key")
            am = st.text_input("Model", env.get("ANTHROPIC_MODEL","claude-3-5-sonnet-20241022"), key="inp_ant_model")
            if st.button("💾 Kaydet", key="btn_ant_save"):
                env.update({"AI_BACKEND":"anthropic","ANTHROPIC_API_KEY":ak,"ANTHROPIC_MODEL":am})
                env_kaydet(env)
                st.session_state.asistan = None
                st.success("Kaydedildi!")
        elif ai_backend == "ollama":
            om = st.text_input("Ollama Model Adi (örn: llama3, mistral)", env.get("OLLAMA_MODEL","llama3"), key="inp_ollama_model")
            if st.button("💾 Kaydet", key="btn_ollama_save"):
                env.update({"AI_BACKEND":"ollama","OLLAMA_MODEL":om})
                env_kaydet(env)
                st.session_state.asistan = None
                st.success("Kaydedildi! Ollama arka planda çalışıyor olmalıdır.")
        elif ai_backend == "gemini":
            ak = st.text_input("Gemini API Key", env.get("GEMINI_API_KEY",""), type="password", key="inp_gemini_key")
            om = st.text_input("Model", env.get("GEMINI_MODEL","gemini-2.5-flash"), key="inp_gemini_model")
            if st.button("💾 Kaydet", key="btn_gemini_save"):
                env.update({"AI_BACKEND":"gemini","GEMINI_API_KEY":ak,"GEMINI_MODEL":om})
                env_kaydet(env)
                st.session_state.asistan = None
                st.success("Kaydedildi!")
        else:
            mp = st.text_input("GGUF Model Yolu", env.get("LLAMA_MODEL_PATH","model.gguf"), key="inp_llama_path")
            gl = st.number_input("GPU Katmanlari (-1=tumu)", value=int(env.get("LLAMA_GPU_LAYERS","-1")), key="inp_gpu")
            if st.button("💾 Kaydet", key="btn_local_save"):
                env.update({"AI_BACKEND":"local","LLAMA_MODEL_PATH":mp,"LLAMA_GPU_LAYERS":str(int(gl))})
                env_kaydet(env)
                st.session_state.asistan = None
                st.success("Kaydedildi!")

    # ── Bildirimler ──────────────────────────────────────────────────────────
    with st.expander("📧 E-posta / Telegram / WhatsApp"):
        bc1, bc2 = st.columns(2)
        with bc1:
            sh = st.text_input("SMTP Sunucu", env.get("SMTP_HOST","smtp.gmail.com"), key="inp_smtp_host")
            su = st.text_input("E-posta Hesabi", env.get("SMTP_USER",""), key="inp_smtp_user")
            tt = st.text_input("Telegram Token", env.get("TELEGRAM_TOKEN",""), type="password", key="inp_tg_token")
        with bc2:
            sp = st.text_input("SMTP Port", env.get("SMTP_PORT","587"), key="inp_smtp_port")
            spw = st.text_input("App Password", env.get("SMTP_PASS",""), type="password", key="inp_smtp_pass")
            tci = st.text_input("Telegram Chat ID", env.get("TELEGRAM_CHAT_ID",""), key="inp_tg_chat")
        al = st.text_input("Alicilar (virgul ile)", env.get("BILDIRIM_ALICILARI",""), key="inp_alicilar")
        wa = st.text_input("WhatsApp (+905...)", env.get("WHATSAPP_NUMARA",""), key="inp_wa")

        if st.button("💾 Bildirim Kaydet", key="btn_bildirim_kaydet"):
            env.update({
                "SMTP_HOST":sh,"SMTP_PORT":sp,"SMTP_USER":su,"SMTP_PASS":spw,
                "BILDIRIM_ALICILARI":al,"TELEGRAM_TOKEN":tt,
                "TELEGRAM_CHAT_ID":tci,"WHATSAPP_NUMARA":wa,
            })
            env_kaydet(env); st.success("Kaydedildi!")

        tc1, tc2, tc3 = st.columns(3)
        
        def guncel_env_kaydet():
            env.update({
                "SMTP_HOST":sh,"SMTP_PORT":sp,"SMTP_USER":su,"SMTP_PASS":spw,
                "BILDIRIM_ALICILARI":al,"TELEGRAM_TOKEN":tt,
                "TELEGRAM_CHAT_ID":tci,"WHATSAPP_NUMARA":wa,
            })
            env_kaydet(env)

        with tc1:
            if st.button("📧 E-posta Test", key="btn_ep_test"):
                guncel_env_kaydet()
                try:
                    from akilli_veri_analisti.eposta_bildirici import EpostaBildirici
                    r = EpostaBildirici.ortamdan_olustur().smtp_gonder("Test", "Dijital Mudur Yrd. test.")
                    (st.success if r.basarili else st.error)(str(r))
                except Exception as e:
                    st.error(str(e))
        with tc2:
            if st.button("📱 Telegram Test", key="btn_tg_test"):
                guncel_env_kaydet()
                try:
                    from akilli_veri_analisti.eposta_bildirici import EpostaBildirici
                    r = EpostaBildirici.ortamdan_olustur().telegram_gonder("Test mesaji.")
                    (st.success if r.basarili else st.error)(str(r))
                except Exception as e:
                    st.error(str(e))
        with tc3:
            if st.button("💬 WA Test", key="btn_wa_test"):
                guncel_env_kaydet()
                try:
                    from akilli_veri_analisti.eposta_bildirici import EpostaBildirici
                    r = EpostaBildirici.ortamdan_olustur().whatsapp_gonder("Test mesaji.")
                    (st.success if r.basarili else st.error)(str(r))
                except Exception as e:
                    st.error(str(e))

    # ── Outlook ──────────────────────────────────────────────────────────────
    with st.expander("🔔 Outlook / Arka Plan Servisi"):
        ok = st.number_input("Kontrol Sikligi (saniye)", value=int(env.get("OUTLOOK_KONTROL_SURESI","60")), key="inp_outlook_sure")
        kw = st.text_input("Kritik Kelimeler", env.get("KRITIK_KELIMELER","acil,kritik,stok"), key="inp_kw")
        if st.button("💾 Kaydet", key="btn_outlook_save"):
            env.update({"OUTLOOK_KONTROL_SURESI":str(int(ok)),"KRITIK_KELIMELER":kw})
            env_kaydet(env); st.success("Kaydedildi!")

# ═══ OGRENME ═══════════════════════════════════════════════════════════════
elif sayfa == "Ogrenme":
    st.markdown("# 📚 Öğrenme & Dosya Yükleme")

    oc1, oc2 = st.columns(2)
    with oc1:
        st.markdown('<div class="sec-header">SQL Dosyalari</div>', unsafe_allow_html=True)
        sql_files = st.file_uploader("SQL / TXT yukle", type=["sql","txt"], accept_multiple_files=True, key="up_sql")
        if sql_files:
            sql_klasor = Path("sql_ornekleri")
            sql_klasor.mkdir(exist_ok=True)
            for f in sql_files:
                (sql_klasor / f.name).write_bytes(f.read())
            st.success(f"{len(sql_files)} SQL kaydedildi.")
            if st.button("Ogrenmeyi Baslat", key="btn_sql_ogren"):
                with st.spinner("Analiz ediliyor..."):
                    try:
                        from akilli_veri_analisti.sql_ogrenici import SqlOgrenici
                        og = SqlOgrenici()
                        oruntuler = og.klasorden_ogren(sql_klasor)
                        st.success(f"✅ {len(oruntuler)} SQL dosyasi ogrenildi!")
                    except Exception as e:
                        st.error(str(e))

    with oc2:
        st.markdown('<div class="sec-header">Excel / Dokuman</div>', unsafe_allow_html=True)
        other = st.file_uploader("Excel, PDF, CSV yukle", type=["xlsx","xls","csv","txt","pdf"], accept_multiple_files=True, key="up_doc")
        if other:
            dok = Path("dokumanlar")
            dok.mkdir(exist_ok=True)
            for f in other:
                (dok / f.name).write_bytes(f.read())
            st.success(f"{len(other)} dokuman kaydedildi.")

    st.divider()
    st.markdown('<div class="sec-header">Sistem Istatistikleri</div>', unsafe_allow_html=True)
    try:
        from akilli_veri_analisti.loglama import AkilliLogger
        ist = AkilliLogger().hata_istatistikleri()
        lc1, lc2, lc3 = st.columns(3)
        lc1.metric("Basarili SQL", ist["toplam_basari"])
        lc2.metric("Hatali SQL", ist["toplam_hata"])
        lc3.metric("Basari Orani", f"%{ist['basari_orani']}")
    except Exception:
        st.info("Henuz log verisi yok.")

# ═══ OCR ═══════════════════════════════════════════════════════════════════
elif sayfa == "OCR":
    st.markdown("# 🔍 OCR — Fatura & Stok Listesi Okuma")
    st.caption("Tedarikci faturasi, taranmis PDF veya stok listesini yukleyin.")

    yuklenen = st.file_uploader(
        "Gorsel / PDF yukle",
        type=["jpg","jpeg","png","pdf","bmp","tiff"],
        key="up_ocr"
    )
    if yuklenen:
        gecici = Path("_ocr_temp") / yuklenen.name
        gecici.parent.mkdir(exist_ok=True)
        gecici.write_bytes(yuklenen.getvalue())
        st.image(yuklenen.getvalue(), caption=yuklenen.name, use_container_width=True) if not yuklenen.name.endswith(".pdf") else None

        if st.button("OCR Baslat", key="btn_ocr_baslat"):
            with st.spinner("Okunuyor... (ilk seferde model indirilebilir)"):
                try:
                    from akilli_veri_analisti.ocr_okuyucu import OcrOkuyucu
                    ocr = OcrOkuyucu()
                    s = ocr.pdf_oku(gecici) if yuklenen.name.endswith(".pdf") else ocr.gorsel_oku(gecici)
                    st.success(s.ozet())
                    with st.expander("Ham Metin"):
                        st.text(s.ham_metin[:3000])
                    if s.bulunan_urunler:
                        import pandas as pd
                        st.markdown("#### Tespit Edilen Kalemler")
                        st.dataframe(pd.DataFrame(s.bulunan_urunler), use_container_width=True)
                except Exception as e:
                    st.error(str(e))
        gecici.unlink(missing_ok=True)

# ═══ SENARYO ═══════════════════════════════════════════════════════════════
elif sayfa == "Senaryo":
    st.markdown("# 📊 Senaryo Analizi — What-If")
    st.caption("Dolar kuru ve maliyet degisimlerinin karliliga etkisini simulasyon ile hesaplayin.")

    sc1, sc2, sc3 = st.columns(3)
    with sc1:
        baz = st.number_input("Baz Karlilik (TL)", value=1_000_000.0, step=100_000.0, key="inp_baz")
    with sc2:
        kur = st.slider("Dolar Kuru Artisi (%)", -20, 50, 10, key="sl_kur")
    with sc3:
        ham = st.slider("Hammadde Artisi (%)", -20, 50, 5, key="sl_ham")

    if st.button("Senaryo Hesapla", key="btn_senaryo"):
        with st.spinner("Hesaplaniyor..."):
            try:
                import plotly.graph_objects as go
                from akilli_veri_analisti.senaryo_analizi import SenaryoAnalizci

                analizci = SenaryoAnalizci()
                sonuclar = analizci.uc_senaryo_analizi(kur, ham)

                carpanlar = [
                    s.senaryo_karlilik / s.baz_karlilik if s.baz_karlilik != 0 else 1.0
                    for s in sonuclar
                ]
                degerler = [baz * c for c in carpanlar]
                labels = ["İyimser", "Baz", "Kötümser"]
                colors = ["#10b981", "#f59e0b", "#ef4444"]

                fig = go.Figure(go.Bar(
                    x=labels, y=degerler,
                    marker_color=colors,
                    text=[f"{v:,.0f} TL" for v in degerler],
                    textposition="auto",
                ))
                fig.update_layout(
                    paper_bgcolor="rgba(0,0,0,0)",
                    plot_bgcolor="rgba(0,0,0,0)",
                    font_color="#e2e8f0",
                    title="Karlilik Senaryolari",
                    yaxis_title="Karlilik (TL)",
                )
                st.plotly_chart(fig, use_container_width=True)

                for s, d in zip(sonuclar, degerler):
                    degisim = s.degisim_yuzde
                    dc = "normal" if degisim >= 0 else "inverse"
                    st.metric(s.senaryo_adi, f"{d:,.0f} TL", f"%{degisim:+.1f}", delta_color=dc)

            except Exception as e:
                st.error(str(e))

# ═══ LOGLAR ════════════════════════════════════════════════════════════════
elif sayfa == "Loglar":
    st.markdown("# 📋 Sistem Loglari")

    try:
        from akilli_veri_analisti.loglama import AkilliLogger
        logger = AkilliLogger()
        ist = logger.hata_istatistikleri()
        lc1, lc2, lc3, lc4 = st.columns(4)
        lc1.metric("Basarili SQL", ist["toplam_basari"])
        lc2.metric("Hatali SQL", ist["toplam_hata"])
        lc3.metric("Basari %", f"%{ist['basari_orani']}")
        lc4.metric("Son Aktivite", ist["son_aktivite"][:10] if ist["son_aktivite"] != "—" else "—")

        if ist["en_sik_hatalar"]:
            st.markdown("#### En Sik Hatalar")
            import pandas as pd
            st.dataframe(pd.DataFrame(ist["en_sik_hatalar"], columns=["Hata", "Adet"]), use_container_width=True)

        log_dosyasi = Path(os.getenv("LOG_KLASORU","C:/Analiz_Raporlari/logs")) / "sistem.log"
        if log_dosyasi.exists():
            with st.expander("Sistem Log (Son 100 Satir)"):
                satirlar = log_dosyasi.read_text(encoding="utf-8", errors="ignore").splitlines()
                st.code("\n".join(satirlar[-100:]), language="text")
    except Exception as e:
        st.info(f"Log verisi yok: {e}")

    if st.session_state.servis:
        st.markdown("#### Son Outlook E-postalari")
        emailler = st.session_state.servis.son_emailler
        if emailler:
            import pandas as pd
            rows = [{
                "Zaman": e.zaman_etiketi,
                "Kimden": e.gonderen[:40],
                "Konu": e.konu[:60],
                "Kritik": "🚨" if e.kritik else "",
            } for e in reversed(emailler)]
            st.dataframe(pd.DataFrame(rows), use_container_width=True)
        else:
            st.info("E-posta alınmadı.")
