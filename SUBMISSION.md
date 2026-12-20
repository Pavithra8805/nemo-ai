# Nemo — Submission Pack

**Role:** AI Full Stack Mobile Engineer · **Company:** Humanity Founders
**Deliverables:** demo video + APK

| Item | Where |
| --- | --- |
| Release APK | `build/app/outputs/flutter-apk/app-release.apk` (~53 MB) |
| Source | `lib/` (Flutter, Dart 3) |
| Run from source | `flutter pub get && flutter run` |
| Re-build APK | `flutter build apk --release` |

Install the APK on an Android phone (enable *Install unknown apps*), or run the
sample in an emulator: `adb install -r build/app/outputs/flutter-apk/app-release.apk`.

---

## Suggested demo video (target ≈ 3–4 min)

Record in portrait, ~1080×1920, screen + optional voiceover. Below is a shot list
with the exact taps and a suggested voiceover line for each beat.

| # | Time | Shot / action | Voiceover |
| --- | --- | --- | --- |
| 1 | 0:00–0:12 | Launch app. Animated **splash**: Nemo mascot waves/breathes, tagline *"Money made feel simple."* Tap **Get started**. | "Hi, I'm Nemo — your AI money companion. Everything you're about to see runs on-device." |
| 2 | 0:12–0:28 | **Auth** screen. Create an account (name/email/password) → **Continue**. *(Alt: mention **Try demo** for a pre-filled workspace.)* | "Signing up is instant — your workspace stays private on the phone." |
| 3 | 0:28–1:05 | **Onboarding — manual**: step through the sections (personal → income → expenses → savings & commitments → goals → challenges). Show that each section is editable and you can go back. | "Nemo asks one simple question at a time. I can edit any section and come back later." |
| 4 | 1:05–1:30 | Switch to **Voice mode**. Nemo asks out loud; answer one question by voice (e.g. income). Show the quick-reply chips as the no-mic fallback. | "Prefer to just talk? Switch to voice — I'll ask, you answer. Chips keep it usable without a mic." |
| 5 | 1:30–2:10 | Open **Statement upload**. Pick a PDF (or tap **Use sample statement**). Show the **processing** pipeline (extract → identify income/expenses → categorise → summarise). Then show the extracted **transactions** and **summary**. | "Upload a bank statement and Nemo reads it on-device — pulling out dates, merchants and amounts, then sorting income from spending." |
| 6 | 2:10–2:30 | Tap a transaction → **review & correct** (edit category/amount). Mention the clear error path if a PDF can't be read. | "Everything is reviewable — fix any line, and if a file can't be read we tell you plainly." |
| 7 | 2:30–3:00 | **Dashboard / workspace**: safe-to-spend card, income vs expenses, savings rate, spending donut, insights, recent transactions. | "Now I have a live financial workspace — safe-to-spend, savings rate, where my money goes, and what to watch." |
| 8 | 3:00–3:35 | **Nemo chat**: ask *"How much can I spend this weekend?"*; then *"Log ₹450 on groceries"* (show the action tag + dashboard update); then *"Set a goal to save ₹50,000"*. | "And I can just talk to Nemo — it actually acts on my money, not just chats." |
| 9 | 3:35–3:55 | **Profile**: show edit fields and the optional **AI (Gemini) API key** setting; explain graceful fallback. End card. | "Add a Gemini key to supercharge it, or keep everything local. That's Nemo." |

### Recording tips
- Use **Android emulator or a phone**; portrait; hide notifications.
- Turn on **Show taps** (developer options) so the grader can follow the flow.
- Keep it under 4 minutes; lead with the splash so the mascot is the first impression.
- If voice recognition is noisy in your room, rely on the quick-reply chips — it still reads well.

---

## Feature checklist (vs. brief)

- [x] Opening/splash experience introducing Nemo (mascot + animations).
- [x] Authentication: sign up, log in, profile, personal workspace (local, private).
- [x] Guided onboarding in **voice and manual** mode covering personal info, income,
      expenses, savings & commitments, goals and challenges — sectioned and editable.
- [x] PDF bank statement upload: preview, processing status, extraction of
      dates/descriptions/amounts, income vs expense detection, categorisation,
      summary, clear errors, and review/correction of extracted data.
- [x] Statement + manual answers merged into a structured profile; manual-only path works.
- [x] Dashboard ("personal financial workspace") + AI companion chat.
- [x] On-device engine with optional Gemini upgrade; no backend required.
