# Nemo — AI Personal Finance Companion

Nemo is an AI-powered personal-finance companion built with **Flutter** for the
Humanity Founders *AI Full Stack Mobile Engineer* hackathon assignment.

It guides a new user through a friendly voice/manual onboarding, understands their
money from a **PDF bank statement**, builds a structured financial profile and turns
it into a live dashboard plus an AI companion you can chat with — all running
**on-device** with no backend, and with an *optional* Gemini upgrade.

---

## Demo & download

- **Demo video** — [watch on Google Drive](https://drive.google.com/file/d/17dyYobb-3ntnWt2sMRP-ea9NOGUkC3Bq/view?usp=sharing)
- **APK (Android)** — [download on Google Drive](https://drive.google.com/file/d/1zSKyqHvYK84z5HZ4WtVqC-jPT5430w5q/view?usp=sharing)

To install the APK, copy it to an Android phone and allow "install from unknown sources".

---

## Highlights

- **Delightful opening** — animated Nemo mascot intro (`nemo_character.png`, `nemo_wave.png`) with a breathing/wave animation.
- **Smooth auth** — create account / log in / profile, persisted locally; plus a one-tap **Try demo** path.
- **Guided onboarding (voice + manual)** — the same questions in two modes:
  - **Manual**: sectioned, editable steps (personal → income → expenses → savings & commitments → goals → challenges), each returnable and editable.
  - **Voice**: Nemo asks out loud, you answer; quick-reply chips + typed fallback when the mic is unavailable.
- **PDF bank statement upload** — pick a PDF, see a processing pipeline, extract dates/descriptions/amounts, auto-identify income vs expense, categorise, summarise, review & correct, and handle unprocessable files with clear errors. A built-in sample statement lets you try it instantly.
- **Personal financial workspace** — safe-to-spend, income vs expenses, savings rate, spending donut, insights and recent transactions.
- **AI companion chat** — ask questions, log an expense, set a goal, or check affordability; the assistant can act on your data.
- **On-device AI engine** with optional Gemini (`gemini-1.5-flash`) when an API key is provided; graceful fallback otherwise.

---

## Screenshots / flow

```
Splash → Auth → Onboarding (voice | manual) → Statement upload → Dashboard ⇄ Nemo chat → Profile
```

---

## Tech stack

| Area | Choice |
| --- | --- |
| Framework | Flutter 3.38.x / Dart 3.10.x, Material 3 |
| State | `provider` (`ChangeNotifierProvider<AppState>`) |
| Storage | `shared_preferences` (JSON) |
| PDF | `syncfusion_flutter_pdf` (on-device text extraction) |
| Files | `file_picker` |
| Voice | `speech_to_text` (on-device) |
| Networking | `http` (optional Gemini) |
| Misc | `intl`, `uuid` |

## Project structure

```
lib/
  main.dart                 # app root, RootGate, MainShell (tabs)
  theme.dart                # NemoColors, theme, nemoCard()
  format.dart               # money()/moneyShort()/pct() (₹, Indian grouping)
  models.dart               # FinancialProfile, ExpenseCategory, Transaction, ...
  state/app_state.dart      # single source of truth (ChangeNotifier)
  services/
    statement_parser.dart   # PDF → transactions (extract + regex + categorise)
    finance_engine.dart     # metrics + insights
    ai_engine.dart          # on-device reasoner + optional Gemini
  screens/
    splash_screen.dart      # animated intro
    auth_screen.dart        # sign up / sign in / demo
    onboarding_screen.dart  # manual guided onboarding
    voice_onboarding.dart   # voice guided onboarding
    statement_screen.dart   # PDF upload + review
    dashboard_screen.dart   # financial workspace
    chat_screen.dart        # AI companion chat
    profile_screen.dart     # profile edit, API key, reset
  widgets/
    common.dart             # buttons, fields, cards, sheet helpers
    charts.dart             # donut / bar / progress ring / sparkline
    nemo_character.dart     # mascot + avatar + typing dots
assets/                     # nemo_character.png, nemo_wave.png
```

---

## Run it

```bash
flutter pub get
flutter run                 # on a connected device/emulator
```

## Build a release APK

```bash
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk
```

## Test & analyse

```bash
flutter analyze
flutter test
```

---

## Try it fast

1. Launch the app → **Get started**.
2. On Auth, tap **Try demo** to jump straight into a populated workspace, **or**
   create an account and complete onboarding (voice or manual).
3. Open **Nemo** tab and try: *"How much can I spend this weekend?"*,
   *"Log ₹450 on groceries"*, *"Set a goal to save ₹50,000"*.

## Notes

- All data stays on the device (no backend). Providing a Gemini API key in
  **Profile → AI** upgrades replies to the cloud model; without it, the
  deterministic on-device engine handles everything.
- Voice onboarding requires microphone permission; if denied, quick-reply chips
  and typing keep the flow fully usable.
- The statement parser is tuned for common Indian bank statements; any file it
  cannot read surfaces a clear, friendly error instead of failing silently.

---

Built for the Humanity Founders AI Full Stack Mobile Engineer assignment.
