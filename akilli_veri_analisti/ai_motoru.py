from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

from .config import ModelAyarlari


@dataclass
class LlamaCppMotoru:
    ayarlar: ModelAyarlari
    _model: object | None = None

    @property
    def model(self) -> object:
        if self._model is None:
            if not Path(self.ayarlar.model_yolu).exists():
                raise FileNotFoundError(f"Model dosyasi bulunamadi: {self.ayarlar.model_yolu}")
            from llama_cpp import Llama

            parametreler = {
                "model_path": str(self.ayarlar.model_yolu),
                "n_ctx": self.ayarlar.context_window,
                "n_gpu_layers": self.ayarlar.n_gpu_layers,
                "verbose": False,
            }
            if self.ayarlar.n_threads > 0:
                parametreler["n_threads"] = self.ayarlar.n_threads
            self._model = Llama(**parametreler)
        return self._model

    def tamamla_stream(
        self,
        sistem_mesaji: str,
        kullanici_mesaji: str,
        max_tokens: int | None = None,
    ) -> Iterable[str]:
        yanit = self.model.create_chat_completion(
            messages=[
                {"role": "system", "content": sistem_mesaji},
                {"role": "user", "content": kullanici_mesaji},
            ],
            temperature=self.ayarlar.temperature,
            max_tokens=max_tokens or self.ayarlar.max_tokens,
            stream=True,
        )
        for parca in yanit:
            secimler = parca.get("choices") or []
            if not secimler:
                continue
            delta = secimler[0].get("delta") or {}
            metin = delta.get("content")
            if metin:
                yield metin

    def tamamla(
        self,
        sistem_mesaji: str,
        kullanici_mesaji: str,
        max_tokens: int | None = None,
    ) -> str:
        return "".join(self.tamamla_stream(sistem_mesaji, kullanici_mesaji, max_tokens=max_tokens))


class OpenAIMotoru:
    def __init__(self, api_key: str | None = None, model: str = "gpt-4o"):
        import os
        self.api_key = api_key or os.getenv("OPENAI_API_KEY")
        self.model = model
        
        try:
            from openai import OpenAI
        except ImportError as hata:
            raise RuntimeError("OpenAI paketi kurulu degil. `pip install openai` komutunu calistirin.") from hata
            
        self.client = OpenAI(api_key=self.api_key)

    def tamamla_stream(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> Iterable[str]:
        response = self.client.chat.completions.create(
            model=self.model,
            messages=[
                {"role": "system", "content": sistem_mesaji},
                {"role": "user", "content": kullanici_mesaji},
            ],
            max_tokens=max_tokens or 1000,
            stream=True,
        )
        for chunk in response:
            if chunk.choices and chunk.choices[0].delta.content:
                yield chunk.choices[0].delta.content

    def tamamla(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> str:
        response = self.client.chat.completions.create(
            model=self.model,
            messages=[
                {"role": "system", "content": sistem_mesaji},
                {"role": "user", "content": kullanici_mesaji},
            ],
            max_tokens=max_tokens or 1000,
        )
        return response.choices[0].message.content or ""


class AnthropicMotoru:
    def __init__(self, api_key: str | None = None, model: str = "claude-3-5-sonnet-20241022"):
        import os
        self.api_key = api_key or os.getenv("ANTHROPIC_API_KEY")
        self.model = model
        
        try:
            import anthropic
        except ImportError as hata:
            raise RuntimeError("Anthropic paketi kurulu degil. `pip install anthropic` komutunu calistirin.") from hata
            
        self.client = anthropic.Anthropic(api_key=self.api_key)

    def tamamla_stream(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> Iterable[str]:
        with self.client.messages.stream(
            max_tokens=max_tokens or 1000,
            system=sistem_mesaji,
            messages=[{"role": "user", "content": kullanici_mesaji}],
            model=self.model,
        ) as stream:
            for text in stream.text_stream:
                yield text

    def tamamla(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> str:
        response = self.client.messages.create(
            max_tokens=max_tokens or 1000,
            system=sistem_mesaji,
            messages=[{"role": "user", "content": kullanici_mesaji}],
            model=self.model,
        )
        return response.content[0].text


class OllamaMotoru:
    def __init__(self, model: str = "llama3"):
        import os
        self.model = model or os.getenv("OLLAMA_MODEL", "llama3")
        try:
            from openai import OpenAI
        except ImportError as hata:
            raise RuntimeError("Ollama destegi icin OpenAI paketi kurulu degil. `pip install openai` calistirin.") from hata
        
        self.client = OpenAI(
            base_url="http://localhost:11434/v1",
            api_key="ollama"  # Ollama API key gerektirmez ama parametre zorunludur
        )

    def tamamla_stream(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> Iterable[str]:
        response = self.client.chat.completions.create(
            model=self.model,
            messages=[
                {"role": "system", "content": sistem_mesaji},
                {"role": "user", "content": kullanici_mesaji},
            ],
            max_tokens=max_tokens or 1000,
            stream=True,
        )
        for chunk in response:
            if chunk.choices and chunk.choices[0].delta.content:
                yield chunk.choices[0].delta.content

    def tamamla(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> str:
        response = self.client.chat.completions.create(
            model=self.model,
            messages=[
                {"role": "system", "content": sistem_mesaji},
                {"role": "user", "content": kullanici_mesaji},
            ],
            max_tokens=max_tokens or 1000,
        )
        return response.choices[0].message.content or ""


class GeminiMotoru:
    def __init__(self, model: str = "gemini-2.5-flash"):
        import os
        self.model = model or os.getenv("GEMINI_MODEL", "gemini-2.5-flash")
        try:
            from google import genai
            from google.genai import types
            self.types = types
        except ImportError as hata:
            raise RuntimeError("Gemini destegi icin `google-genai` paketi kurulu degil.") from hata
        
        self.client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))

    def tamamla_stream(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> Iterable[str]:
        response = self.client.models.generate_content_stream(
            model=self.model,
            contents=kullanici_mesaji,
            config=self.types.GenerateContentConfig(
                system_instruction=sistem_mesaji,
                max_output_tokens=max_tokens or 1000,
            )
        )
        for chunk in response:
            if chunk.text:
                yield chunk.text

    def tamamla(self, sistem_mesaji: str, kullanici_mesaji: str, max_tokens: int | None = None) -> str:
        import time
        max_retries = 5
        for attempt in range(max_retries):
            try:
                response = self.client.models.generate_content(
                    model=self.model,
                    contents=kullanici_mesaji,
                    config=self.types.GenerateContentConfig(
                        system_instruction=sistem_mesaji,
                        max_output_tokens=max_tokens or 1000,
                    )
                )
                return response.text or ""
            except Exception as e:
                hata_metni = str(e)
                if "503" in hata_metni or "429" in hata_metni or "UNAVAILABLE" in hata_metni or "overloaded" in hata_metni.lower():
                    if attempt < max_retries - 1:
                        time.sleep(5 * (attempt + 1))  # 5s, 10s, 15s, 20s...
                        continue
                raise e
        return ""


def motor_olustur() -> object:
    import os
    from pathlib import Path
    
    backend = os.getenv("AI_BACKEND", "local").lower()
    if backend == "openai":
        return OpenAIMotoru(model=os.getenv("OPENAI_MODEL", "gpt-4o"))
    elif backend == "anthropic":
        return AnthropicMotoru(model=os.getenv("ANTHROPIC_MODEL", "claude-3-5-sonnet-20241022"))
    elif backend == "ollama":
        return OllamaMotoru(model=os.getenv("OLLAMA_MODEL", "llama3"))
    elif backend == "gemini":
        return GeminiMotoru(model=os.getenv("GEMINI_MODEL", "gemini-2.5-flash"))
    else:
        model_yolu = Path(os.getenv("LLAMA_MODEL_PATH", "model.gguf"))
        from .config import ModelAyarlari
        return LlamaCppMotoru(
            ModelAyarlari(
                model_yolu=model_yolu,
                context_window=int(os.getenv("LLAMA_CONTEXT_WINDOW", "4096")),
                n_gpu_layers=int(os.getenv("LLAMA_GPU_LAYERS", "-1")),
                n_threads=int(os.getenv("LLAMA_THREADS", "0")),
            )
        )
