"""Minimal stdlib-only client demo for Basalt v0.7.3 + Qwen4-35B-A3B.

Demonstrates:
1. Soft slot affinity via `x-session-id` (keeps system prompt warm in KV cache).
2. Adaptive thinking toggle via `chat_template_kwargs.enable_thinking`.
"""

from __future__ import annotations

import json
import os
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any


def load_dotenv(env_path: Path) -> None:
    if not env_path.exists():
        return
    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        os.environ.setdefault(key.strip(), value.strip())


def chat_completion(
    *,
    base_url: str,
    api_key: str,
    model: str,
    system_prompt: str,
    user_prompt: str,
    session_id: str,
    enable_thinking: bool = False,
    max_tokens: int = 512,
) -> tuple[dict[str, Any], float]:
    url = f"{base_url.rstrip('/')}/chat/completions"
    payload: dict[str, Any] = {
        "model": model,
        "messages": [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_prompt},
        ],
        "temperature": 0.2,
        "max_tokens": max_tokens,
        "chat_template_kwargs": {"enable_thinking": enable_thinking},
    }
    headers = {
        "Content-Type": "application/json",
        "x-session-id": session_id,
    }
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"

    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers=headers,
        method="POST",
    )
    t0 = time.perf_counter()
    with urllib.request.urlopen(req, timeout=120) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    elapsed = time.perf_counter() - t0
    return data, elapsed


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    load_dotenv(repo_root / ".env")

    base_url = os.getenv("BASALT_BASE_URL", "http://127.0.0.1:8081/v1")
    api_key = os.getenv("BASALT_API_KEY", "")
    model = os.getenv("BASALT_MODEL", "qwen4-35b-a3b-nvfp4")

    system_prompt = (
        "Ты лаконичный инженерный ассистент. Отвечай строго на русском языке, "
        "коротко и по делу."
    )

    print(f"Target: {base_url} | Model: {model}")
    try:
        # 1. Fast mode (no thinking) with stable x-session-id
        resp1, dt1 = chat_completion(
            base_url=base_url,
            api_key=api_key,
            model=model,
            system_prompt=system_prompt,
            user_prompt="Назови 3 главных плюса KV-кэша в локальных LLM в одном списке.",
            session_id="demo-fast-slot-1",
            enable_thinking=False,
        )
        msg1 = resp1["choices"][0]["message"]["content"]
        usage1 = resp1.get("usage", {})
        print(f"\n[1] Fast (enable_thinking=False) | {dt1:.2f}s | usage={usage1}")
        print(msg1)

        # 2. Same x-session-id -> reuses warm prompt cache, now with thinking enabled
        resp2, dt2 = chat_completion(
            base_url=base_url,
            api_key=api_key,
            model=model,
            system_prompt=system_prompt,
            user_prompt="Сколько 16K контекстов с kv=int8 поместится в 1 ГБ VRAM, если 1 токен ~ 64 КБ? Кратко.",
            session_id="demo-fast-slot-1",
            enable_thinking=True,
        )
        msg2 = resp2["choices"][0]["message"]["content"]
        usage2 = resp2.get("usage", {})
        print(f"\n[2] Adaptive Thinking (enable_thinking=True) | {dt2:.2f}s | usage={usage2}")
        print(msg2)
    except urllib.error.URLError as exc:
        print(f"ERROR: Could not reach {base_url}: {exc}")
        raise SystemExit(1) from exc


if __name__ == "__main__":
    main()
