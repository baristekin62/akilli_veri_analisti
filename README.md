# Akilli Veri Analisti / Otonom Veri Muhendisi

Yerel kaynaklari kullanan, Mikro ERP SQL Server verisi, SQL ornekleri, Excel/TXT dokumanlari ve yerel Llama modeliyle calisan Python tabanli asistan iskeleti.

## Kurulum

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
```

`.env` dosyasinda SQL Server, GGUF model yolu, dokuman klasoru ve cikti klasorunu guncelleyin.

NVIDIA GPU ile `llama-cpp-python` kullanmak icin paketin CUDA destekli kurulmasi gerekir. Ortama gore CMake/CUDA ayarlari degisebilir; standart CPU kurulumu calisir ama GPU hizini kullanmaz.

## Hizli kullanim

SQL baglanti bilgilerini uygulamanin sormasi ve test etmesi:

```powershell
python -m akilli_veri_analisti.cli sql-baglanti
```

Baglanti testi basarili olursa uygulama bilgileri `.env` dosyasina yazmak isteyip istemediginizi sorar. Dogrudan belirli bir dosyaya yazmak icin:

```powershell
python -m akilli_veri_analisti.cli sql-baglanti --env-yaz .env
```

Her sabah 5 maddelik stratejik oncelik sunan giris ekrani:

```powershell
python -m akilli_veri_analisti.cli giris-ekrani --calistir
```

Komutu sadece gormek icin:

```powershell
python -m akilli_veri_analisti.cli giris-ekrani
```

Agentic akis: once planla, eksik bilgi varsa Baris'tan iste, onaydan sonra uygula:

```powershell
python -m akilli_veri_analisti.cli agent --env .env "Mart 2026 hedefi icin fire analizini ziple ve dashboard olarak sun" --sql-klasoru .\ornekler\sql --dokuman-klasoru .\dokumanlar --dashboard --powerbi
```

BarisAsistan ile dogrudan SQL calistirip Excel/Zip uretmek:

```powershell
python -m akilli_veri_analisti.cli baris-sql "SELECT TOP 100 * FROM [STOKLAR] WHERE sto_elde_kalan < 10" --dosya-adi Kritik_Stok_Raporu
```

SQL sonucundan Power BI / BI araclari icin veri paketi uretmek:

```powershell
python -m akilli_veri_analisti.cli baris-sql --env .env "SELECT TOP 100 * FROM [STOKLAR]" --dosya-adi Stok_Raporu --powerbi-paket
```

Excel veya CSV dosyasindan Power BI uyumlu paket uretmek:

```powershell
python -m akilli_veri_analisti.cli powerbi-paket --excel .\ciktilar\SatisDatasi.xlsx --paket-adi SatisDatasi_Modeli --cikti-klasoru .\ciktilar
```

Python icinden en sade kullanim:

```python
from akilli_veri_analisti import BarisAsistan

asistan = BarisAsistan(
    conn_str="DRIVER={SQL Server};SERVER=YOUR_SERVER_NAME;DATABASE=MikroDB_V16;UID=YOUR_USER;PWD=YOUR_PASSWORD;",
    output_path="C:/Analiz_Raporlari/",
)

sorgu = "SELECT TOP 100 * FROM [STOKLAR] WHERE sto_elde_kalan < 10"
sonuc = asistan.sql_calistir_ve_paketle(sorgu, "Kritik_Stok_Raporu")
print(sonuc)
```

BarisAsistan beyin moduluyle dogal dilden rapor almak:

```powershell
python -m akilli_veri_analisti.cli baris-ai "Mart 2026 hedefi icin fire analizini ziple" --sql-klasoru .\ornekler\sql --depofonksiyon .\depofonksiyon.txt --dosya-adi Fire_Analizi
```

148 dokuman icin LlamaIndex RAG bellegi kurmak:

```powershell
python -m akilli_veri_analisti.cli indeks-kur --env .env --dokuman-klasoru .\dokumanlar
```

RAG belleginde arama yapmak:

```powershell
python -m akilli_veri_analisti.cli ara --env .env "ABC analizi hangi stok tablolarini kullaniyor?"
```

SQL oruntulerini okuyup soru sormak:

```powershell
python -m akilli_veri_analisti.cli sor "Stok degeri en hizli artan 10 kalemi goster" --sql-klasoru .\ornekler\sql
```

Basarili SQL dosyalarindan Mikro ERP schema mapping cikarmak:

```powershell
python -m akilli_veri_analisti.cli schema --env .env --sql-klasoru .\ornekler\sql --json .\ciktilar\schema_mapping.json
```

Onayli otonom rapor akisi:

```powershell
python -m akilli_veri_analisti.cli raporla --env .env "Raporu cek ve dashboard hazirla" --sql-klasoru .\ornekler\sql --cikti-klasoru .\ciktilar --dashboard
```

Onay sorusunu atlamak icin:

```powershell
python -m akilli_veri_analisti.cli raporla --env .env "Son 7 gunluk fire analizini hazirla" --sql-klasoru .\ornekler\sql --cikti-klasoru .\ciktilar --dashboard --onayla
```

Sabah 5 maddelik stratejik oncelik listesi:

```powershell
python -m akilli_veri_analisti.cli dashboard
```

Excel dosyalarini paralel okuyup bellekte analiz etmek:

```powershell
python -m akilli_veri_analisti.cli excel-ozet .\veri\satis.xlsx .\veri\stok.xlsx
```

Excel dosyasindan yerel web dashboard hazirlamak:

```powershell
python -m akilli_veri_analisti.cli dashboard-web .\ciktilar\SatisDatasi.xlsx --cikti-klasoru .\ciktilar --calistir
```

Basit scikit-learn tahmini:

```powershell
python -m akilli_veri_analisti.cli tahmin --env .env .\veri\stok.xlsx --tarih-kolonu Tarih --deger-kolonu StokMiktari --hedef-tarih 2026-03-31
```

Python icinden tahmin:

```python
from akilli_veri_analisti import predict_sales

sonuc = predict_sales(SatisDatasi, tarih_kolonu="Tarih", satis_kolonu="Satis", hedef_tarih="2026-03-31")
print(sonuc.metin())
```

## Tasarim notlari

- En kritik 10 SQL dosyasi `System Prompt` icine gomulur; bu sayede her istekte dokuman aramasi yapilmaz.
- 148 dokuman icin `llama-index` + FastEmbed tabanli kalici RAG indeksi kurulabilir.
- Basarili SQL dosyalari schema mapping'e cevrilir; tablo ve JOIN iliskileri SQL uretim promptuna eklenir.
- Excel okuma `ProcessPoolExecutor` ile cekirdeklere dagitilir.
- Llama modeli `n_ctx=4096` ve `n_gpu_layers=-1` varsayilaniyla GPU katmanlarini kullanmaya hazirdir.
- SQL calistirma varsayilan olarak guvenli modda yalnizca `SELECT` ve `WITH` sorgularina izin verir.
- Dogal dil sorgu sonucu `SatisDatasi` adli Pandas DataFrame olarak bellekte tutulur.
- Rapor pipeline'i `SatisDatasi` verisini Excel'e yazar ve `zipfile` ile sikistirir.
- `BarisAsistan` sinifi pyodbc ile dogrudan baglanir, sorgu sonucunu `SatisDatasi` DataFrame'i olarak saklar, Excel uretir ve zipler.
- `BarisAsistan.dogal_dilden_raporla(...)` yerel llama-cpp modeliyle SQL uretir; SQL hatasi alirsa `depofonksiyon.txt` icerigini dikkate alarak sorguyu duzeltip tekrar dener.
- `sql-baglanti` komutu SQL Server bilgilerini interaktif sorar, `SELECT DB_NAME(), @@SERVERNAME` testi yapar ve onayla `.env` yazar.
- `powerbi-paket` komutu BI araclari icin `SatisDatasi.xlsx`, `SatisDatasi.csv`, opsiyonel `SatisDatasi.parquet`, `SatisDatasi_schema.json`, kullanim notu ve zip arsivi uretir.
- `agent` komutu Planla -> Uygula -> Isle -> Sun akisini yonetir; baglanti, SQL ornegi, depo filtresi veya tahmin kolonu eksikse once Baris'tan bilgi ister.
- `giris-ekrani` Streamlit uygulamasi her sabah 5 stratejik oncelik, SatisDatasi metrikleri ve Plotly bar/line/pie grafiklerini sunar.
- `predict_sales()` fonksiyonu scikit-learn lineer regresyonuyla gelecek ay satis/hedef tahmini dondurur.
- LangChain kullanmak isteyen kodlar icin `BarisAsistan.langchain_llm_olustur()` opsiyonel LlamaCpp nesnesi dondurur.
- Dashboard katmani hem Plotly HTML hem de Streamlit uygulamasi uretir.
- Karmasik isteklerde CLI once kullaniciya gorunur bir `Is Plani` sunar; onaydan sonra SQL -> Excel -> Zip -> Dashboard adimlarini calistirir.
- Basit stok/hedef tahmini icin `scikit-learn` LinearRegression ornegi vardir.
- Kucuk tablolar PandasAI `SmartDataframe` ile bellege alinabilir; kutuphane yoksa klasik Pandas ozetiyle devam edilir.
- Tum kullaniciya donen mesajlar Turkce olacak sekilde kurgulanmistir.
