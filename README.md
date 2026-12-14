# Qwen4-35B-A3B Local Kit (Basalt v0.7.3 + OpenCode)

Готовый стартовый набор для локального запуска **Qwen4-35B-A3B (NVFP4 + DFlash2)** на **одной видеокарте с 16 ГБ VRAM и 32 ГБ ОЗУ** под Windows.

Набор включает два проверенных режима работы, фоновый запуск без консольных окон (`conhost.exe --headless`), переключатель режимов, PowerShell-watchdog, конфиг для **OpenCode** (128K контекст + Vision) и клиентский Python-пример с `x-session-id` (slot affinity) и адаптивным thinking.

---

## Железо и реальные замеры

Проверено на стенде: **RTX 5060 Ti 16 GB VRAM + 32 GB DDR4 + NVMe SSD (Windows 11, без AVX-512)**.

| Сценарий | Конфиг | Скорость генерации (decode) | Prefill / TTFT | Expert cache hit |
|---|---|---:|---:|---:|
| Быстрый JSON / API-ответ (тёплый кэш) | `api_16k` (`kv=int8`, 2 слота) | **120–160 tok/s** (пики до 215 tok/s) | **0.3–0.5 с** | **97–98%** (`pcie=0%`) |
| Длинный вход ~13K токенов | `api_16k` (`kv=int8`) | **95–105 tok/s** | **2 500–2 900 tok/s** | **97–98%** |
| Кодогенерация (512 ток.) | `api_16k` / `coding_128k` | **150–165 tok/s** | **0.6 с** | **97.2%** |
| Кодинг-агент (OpenCode + скриншоты) | `coding_128k` (`kv=nvfp4`, 128K) | **85–140 tok/s** | зависит от длины | `vision=dynamic` |

> **Зачем `resident-budget-gib: 5.2`?** Модель весит ~19.8 GiB. На 16 GB VRAM + 32 GB RAM явное ограничение RAM-кэша экспертов (`5.0–5.2 GiB`) не даёт Windows уходить в своп и держит ~97–98% попаданий в горячий кэш экспертов. Если у тебя **64 GB RAM**, можешь поднять `resident-budget-gib` до `10.0–12.0` или убрать этот параметр вовсе.

---

## Два режима из коробки

| Режим | Порт | Контекст | KV-кэш | Слоты | Особенности |
|---|---:|---:|---|---:|---|
| **1. Fast API** (`configs/basalt_api_16k.json`) | `:8081` | `16 384` | `int8` | **2 параллельных** | `--lazy` + автовыгрузка через 10 мин простоя (`idle-unload: 600`), `grammar: true`, `reasoning-effort: none` |
| **2. Coding + Vision** (`configs/basalt_coding_128k.json`) | `:8082` | **`131 072` (128K)** | `nvfp4` | 1 | Встроенный `vision: dynamic` (можно кидать скриншоты), `reasoning-effort: high`, `force-call-on-reopen: true` для OpenCode |

Оба режима используют:
- **`script-filter: "ban-cjk"`** — на уровне сэмплера блокирует случайные китайские иероглифы в русских ответах.
- **`ple-io: "direct"`** — прямой I/O с NVMe для быстрой загрузки весов (~27 с).
- **`prompt-cache-root: 512` + `checkpoint-pool-mib`** — сохранение общего системного префикса в памяти, чтобы повторные запросы стартовали за `0.3–0.4 с`.

---

## Установка за 10 минут

### 1. Скачай Basalt v0.7.3 и веса модели
1. Скачай релиз **Basalt v0.7.3** для Windows x64 и распакуй, например, в `C:\Basalt\basalt-v0.7.3-windows-x64\`.
2. Скачай квантованные веса **`Swift-Qwen4-35B-A3B-NVFP4.basalt`** (~20 ГБ) с HuggingFace и положи в `C:\Basalt\models\Swift-Qwen4-35B-A3B-NVFP4.basalt` (обязательно на **NVMe SSD**, не на HDD).

### 2. Настрой `.env`
Скопируй шаблон и укажи свои пути + локальный API-ключ:
```powershell
copy .env.example .env
```
Отредактируй `.env`:
```ini
BASALT_DIR=C:\Basalt
BASALT_EXE=C:\Basalt\basalt-v0.7.3-windows-x64\bin\basalt.exe
BASALT_PYTHON=python
BASALT_API_KEY=my-strong-local-key-123
```

### 3. Запусти через менеджер режимов
Запусти двойным кликом или из PowerShell:
```powershell
.\scripts\mode_manager.bat
```
- **[1]** — поднять быстрый API (`:8081`, 16K, 2 слота) в фоне без консольного окна.
- **[2]** — переключиться в режим OpenCode (`:8082`, 128K + Vision).
- **[3]** — остановить Basalt и полностью освободить VRAM.
- **[4]** — проверить `/health` и загрузку видеопамяти (`nvidia-smi`).

---

## Подключение OpenCode (128K + Vision)

1. Скопируй `configs/opencode.json.example` в папку своего проекта как `opencode.json` (или в глобальный конфиг OpenCode).
2. Впиши в `"apiKey"` значение из `.env` (или оставь `"local"` — в режиме Coding `:8082` ключ опционален, если сервер слушает только `127.0.0.1`).
3. Переключи сервер на режим `[2]` в `mode_manager.bat` и запускай `opencode`.

---

## Клиентские фишки (`examples/client_demo.py`)

Скрипт не требует внешних пакетов (только stdlib Python 3.10+):
```powershell
python examples\client_demo.py
```

Что внутри:
1. **`x-session-id` (Soft Slot Affinity)** — передавая стабильный `x-session-id` для однотипных задач (например, `extractor-v1` vs `summary-v1`), ты привязываешь запросы к одному слоту Basalt, и системный промпт остаётся горячим в KV-кэше (`TTFT` падает в 3–4 раза).
2. **Adaptive Thinking** — в `api_16k` по умолчанию `reasoning-effort: none` (максимальная скорость), но для сложного запроса можно точечно включить рассуждение через `chat_template_kwargs: {"enable_thinking": true}`.

---

## Автоподдержание (Watchdog)

Для проверки и автоперезапуска API-сервера по расписанию (Task Scheduler):
```powershell
# Только проверка статуса (exit 0 = OK, exit 1 = DOWN)
powershell -ExecutionPolicy Bypass -File .\scripts\watchdog.ps1 -Mode api -CheckOnly

# Проверка + автоматический фоновый запуск, если упал
powershell -ExecutionPolicy Bypass -File .\scripts\watchdog.ps1 -Mode api
```

---

## Тюнинг под другое железо

- **24 GB VRAM (RTX 3090 / 4090 / 5090):** вся модель поместится в VRAM целиком — убери `resident-budget-gib` и подними `max-running` до `4`.
- **16 GB VRAM + 64 GB RAM:** подними `resident-budget-gib` до `10.0` (или удали строку) — все эксперты будут жить в RAM без обращений к SSD.
- **12 GB VRAM (RTX 3060 / 4070):** снизь `vram-reserve-mib` до `400`, `max-running` до `1`, `kv` поставь `"nvfp4"` даже в `api_16k`.

---

## Структура репозитория

```text
qwen4-basalt-kit/
├── configs/
│   ├── basalt_api_16k.json        # Быстрый 2-слотовый API (16K, kv=int8, lazy)
│   ├── basalt_coding_128k.json    # Режим кодинг-агента (128K, kv=nvfp4, vision)
│   └── opencode.json.example      # Шаблон подключения OpenCode
├── scripts/
│   ├── start_api_16k.bat          # Запуск :8081 (поддерживает --headless)
│   ├── start_coding_128k.bat      # Запуск :8082 (поддерживает --headless)
│   ├── mode_manager.bat           # Интерактивное переключение режимов
│   └── watchdog.ps1               # Проверка /health и фоновый автоперезапуск
├── examples/
│   └── client_demo.py             # Демо x-session-id + adaptive thinking (stdlib)
├── .env.example
├── .gitignore
├── LICENSE
└── README.md
```

## Лицензия

Конфиги, скрипты и примеры распространяются под лицензией **MIT**. Права на движок **Basalt** и веса **Qwen4** принадлежат их авторам.
