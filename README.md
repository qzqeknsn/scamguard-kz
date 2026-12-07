# 🛡 ScamGuard KZ

A working prototype that checks whether an SMS or messenger message is a scam, in
**Russian, Kazakh and English** (including mixed RU/KZ). It has three parts:

| Part | Where | What it does |
|---|---|---|
| Backend (FastAPI) | `app/` | `POST /predict`, `GET /health`, serves the web demo |
| Telegram bot (aiogram 3) | `bot/` | forward or paste a message and get a verdict with reasons |
| Web demo (plain HTML/JS) | `web/index.html` | textarea, verdict card, 6 examples, RU / KZ / EN switcher |

> ⚠️ This is a **student prototype**. Its verdict is a second opinion, not proof.
> All data in this repository is invented: no real people, phone numbers, cards or domains.

---

## How it works

```
raw text ──► preprocess()  ──► anonymised, lower-case text   (raw text is dropped here)
              │  +7 701 … → <PHONE>, 4400 … → <CARD>, "Айгерим Б." → <NAME>
              ▼
         ┌──────────────┐        ┌───────────────────────────────────────────┐
         │ rules.py     │        │ model.joblib                              │
         │ links, urgency,       │ TF-IDF char 2-5 + word 1-2 → LogisticReg. │
         │ SMS code/CVV, prizes, │ (or optional transformer)                 │
         │ fees, bank/courier/   └───────────────┬───────────────────────────┘
         │ state impersonation │                 │ p_model
         └──────┬───────┘                        ▼
                │ reasons + strong rules ──► p_final = 1 − (1 − p_model) · Π(1 − w_strong)
                ▼                                 │
          human-readable reasons      label = scam if p_final ≥ THRESHOLD (config.py, 0.5)
```

* **Rules** (`app/rules.py`) give explainability. Each rule has a keyword list **per language**,
  a reason in RU/KK/EN and a weight. *Strong* rules (short link, look-alike domain, asking for
  an SMS code/CVV, prize, small fee, "security service", hijacked-friend phrases, money to a
  card number) **raise** the model's probability. They never lower it.
* Warnings such as "никому не сообщайте код" / "кодты ешкімге айтпаңыз" / "never share this
  code" are recognised, so genuine bank OTP messages are **not** flagged.
* **No model?** If `model.joblib` is missing, the API runs in `rules_only` mode, using
  `P = 1 − Π(1 − w)` over all fired rules, and says so in `mode` and `notes`.

---

## 1. Setup

Requires Python 3.11 or newer.

```bash
cd scamguard-kz
python3.11 -m venv .venv && source .venv/bin/activate    # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env                                       # add BOT_TOKEN for the bot
```

## 2. Train the model (about 2 seconds)

```bash
python train.py        # reads data/dataset.csv, prints metrics, writes model.joblib
```

You can skip this step: the API then works in rules-only mode.

## 3. Run the backend + web demo

```bash
uvicorn app.main:app --reload
```

* Web demo: <http://localhost:8000/>
* Swagger docs: <http://localhost:8000/docs>
* Health: `curl localhost:8000/health`

```bash
curl -s localhost:8000/predict -H 'Content-Type: application/json' \
  -d '{"text": "Служба безопасности Kaspi: срочно назовите код из SMS"}'
```

```json
{
  "label": "scam", "confidence": 0.94, "scam_type": "bank_security", "language": "ru",
  "reasons": ["Просят секретные данные («назовите код») — банк никогда не спрашивает код из SMS, CVV или пароль",
              "Выдаёт себя за «службу безопасности» …", "Давление срочностью («срочно») …", "Упоминает банк (kaspi) …"],
  "scam_probability": 0.94, "model_probability": 0.72, "rules_fired": ["secret_request", "..."],
  "mode": "model+rules", "model": "model.joblib", "notes": []
}
```

The required fields are `label`, `confidence`, `scam_type`, `reasons` and `language`. The rest
are extras for debugging and for the report. You can also send `"lang": "ru"|"kk"|"en"` to get the
reasons in that language (the web demo does this). Empty text and texts over 5000 characters
return **422**.

`confidence` is the confidence in the chosen label: 0.94 for "scam" means a 94% scam
probability, and 0.80 for "safe" means a 20% scam probability.

### Online demo (GitHub Pages)

**Live:** <https://qzqeknsn.github.io/scamguard-kz/>

GitHub Pages can't run a Python server, so there the page loads
[Pyodide](https://pyodide.org) (Python compiled for the browser) and runs **the same code from
`app/`**: rules, anonymisation and the TF-IDF + LR model, which is trained on `data/dataset.csv`
when the page opens (about 10 s the first time, then cached). The text never leaves the browser.
Locally you can try this mode with `?engine=browser`.

Every push to `main` runs `.github/workflows/pages.yml`: tests on Python 3.11, then deploy.

## 4. Run the Telegram bot

1. Create a bot with [@BotFather](https://t.me/BotFather) and copy the token into `.env` → `BOT_TOKEN=…`
2. Keep the backend running (step 3), then:

```bash
python -m bot.bot
```

Send `/start`, then paste or forward a message. The bot replies in the message's language
(mixed RU/KZ → Russian) with the verdict, confidence, scam type, reasons and the reminder
*"This is a second opinion, not proof. Verify with your bank or contact."* Stickers, voice
and photos without a caption get a polite "send text" reply. Long texts are cut to 4000
characters. If the backend is down, the bot says the service is unavailable.

## 5. Docker (backend + bot)

```bash
cp .env.example .env    # set BOT_TOKEN
docker compose up --build
```

The image trains the model at build time. The backend is on <http://localhost:8000>, and the bot
talks to it at `http://backend:8000`. To run only the API: `docker compose up --build backend`.

## 6. Tests

```bash
pytest -q
```

There are 44 tests. Every verdict test runs twice: with the trained model and in rules-only mode.
They cover a fake bank message (RU), a prize with a short link (KZ), a genuine bank notification,
a genuine OTP with a warning, a mixed RU/KZ courier fee, a look-alike domain with urgency (EN), a
hijacked account (KZ), money to a card number, empty and too-long input, card numbers never echoed
or logged, phone/name anonymisation, language detection, and bot reply formatting.

---

## Reproducing the metrics for the report

```bash
python train.py --seed 42     # precision / recall / F1 + confusion matrix (val + test)
python evaluate.py            # rules only vs model only vs model+rules, per language
```

* **The test set contains real messages only** (`source == real`). Synthetic examples only go
  to train/val. Duplicates of test messages are removed from train/val.
* `train.py` reports the **ML model alone**. `evaluate.py` reports the **full API pipeline**
  (what users see) on the same test split and compares it with rules alone.
* Files written: `model.joblib`, `model.metrics.json` (seed, threshold, all numbers) and
  `model.test_split.csv` (the anonymised test messages).
* For stable numbers, repeat with several seeds (`--seed 1 … 5`) and report mean ± std.

### ⚠️ Honest note about the seed dataset

`data/dataset.csv` has **70 invented messages** (32 scam / 38 safe) so the project runs out of
the box. Rows marked `real` are realistic messages written from publicly described scam
patterns. They are **not** collected messages. Also, the rules were written while looking at
these examples, so **rules-only scores on the seed set are optimistic**. Use the seed metrics as
a smoke test only.

Seed-set output (seed 42, threshold 0.5, 16 test messages):

| Pipeline | Precision | Recall | F1 |
|---|---|---|---|
| model only (TF-IDF + LR, 54 training messages) | 0.83 | 0.63 | 0.71 |
| model + rules (API) | 0.89 | 1.00 | 0.94 |
| rules only (in-sample, optimistic) | 1.00 | 1.00 | 1.00 |

**For the report:** collect a few hundred real messages (your own inbox, volunteers with
consent, public warning pages of banks or police). **Anonymise them before saving**: run them
through `app.preprocess.anonymise` or edit them by hand. Mark them `source=real` and retrain.

### Dataset format

`data/dataset.csv`, UTF-8:

| column | values |
|---|---|
| `text` | the message (anonymised!) |
| `label` | `scam` / `safe` |
| `language` | `ru` / `kk` / `en` / `mixed` |
| `scam_type` | `bank_security` / `prize_payout` / `delivery` / `hijacked_account` / `other` / empty for safe |
| `source` | `real` / `synthetic` |

---

## Optional: transformer upgrade

1. Open `notebooks/transformer_colab.ipynb` in Google Colab (GPU runtime). It fine-tunes
   `cointegrated/rubert-tiny2` or `xlm-roberta-base` with **the same preprocessing and split**,
   then saves `transformer_model.zip`.
2. Unzip into the project and run:

```bash
pip install -r requirements-transformer.txt
USE_TRANSFORMER=true TRANSFORMER_PATH=./transformer_model uvicorn app.main:app
```

`/predict` keeps the same interface and rules. If the transformer fails to load, the API logs a
warning and falls back to `model.joblib`.

---

## Configuration (`app/config.py`, override with environment variables / `.env`)

| Variable | Default | Meaning |
|---|---|---|
| `SCAM_THRESHOLD` | `0.5` | scam if probability ≥ threshold |
| `MODEL_PATH` | `model.joblib` | scikit-learn pipeline |
| `RULE_BOOST` | `true` | let strong rules raise the model score |
| `USE_TRANSFORMER` / `TRANSFORMER_PATH` | `false` / `./transformer_model` | optional transformer |
| `MAX_TEXT_CHARS` | `5000` | API input limit |
| `BOT_TOKEN`, `API_URL` | – / `http://localhost:8000` | bot settings |

## Privacy

* Phone numbers, card numbers (including masked ones such as `*1234`), e-mails, personal names and
  long numbers are replaced with `<PHONE>`, `<CARD>`, `<EMAIL>`, `<NAME>`, `<NUM>` **before** any
  logging. Only the anonymised text (first 200 characters) is logged.
* Nothing is stored: there is no database, and the bot does not log message text.
* Name detection is heuristic: a name after a greeting, "Имя Ф.", and a list of common names.
  Extend `COMMON_NAMES` in `app/preprocess.py` for your data.

## Project structure

```
app/
  config.py            settings (threshold, paths, flags)
  preprocess.py        anonymisation + lowercase
  language.py          RU / KK / EN / mixed detector
  rules.py             keyword lists per language, reasons, weights, scam types
  predictor.py         rules + model → final verdict
  transformer_model.py optional Hugging Face model
  main.py              FastAPI app
bot/                   Telegram bot (texts.py = all bot texts, testable)
web/index.html         web demo
data/dataset.csv       seed dataset (invented)
train.py               training + metrics
evaluate.py            full-pipeline evaluation for the report
notebooks/             Colab outline for the transformer
tests/                 pytest
```

## Extending the rules

Add a keyword to the right list in `KEYWORDS` in `app/rules.py` (keywords match word
beginnings, so `"срочн"` covers срочно / срочная). To add a new rule, add a `KEYWORDS`
category, a `REASONS` entry in 3 languages and a `RULE_WEIGHTS` entry. Then add a test.
