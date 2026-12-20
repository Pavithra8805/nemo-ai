# Nemo AI — Demo Video Script

**Role:** AI Full Stack Mobile Engineer — Humanity Founders
**Target length:** ~3–4 minutes
**Format:** screen recording (phone APK preferred, or the Chrome preview at `http://localhost:8080/`)
**Tip:** keep it one continuous take, speak naturally, and let the animations breathe for a beat before talking.

---

## Before you hit record
- [ ] Fresh install (or **Profile → Reset** so the app starts clean)
- [ ] Phone silent / notifications off, WiFi stable
- [ ] Screen recording at 1080p, mic on
- [ ] Have the sample bank statement ready (or use the built-in **Try a sample statement**)
- [ ] Rehearse the two Nemo questions you'll ask

---

## 0:00 – 0:20 · Intro + Hook

**On screen:** Splash screen with Nemo floating (it now waits for your tap).

**Say this first — short self-introduction:**
> "Hi, I'm **[Your Name]**. This is my submission for the **AI Full Stack Mobile Engineer** role at Humanity Founders. I built **Nemo AI** — a Flutter app with an AI companion that actually understands your money."

**Then the hook:**
> "Most finance apps give you numbers. Nemo gives you a companion — an AI that talks to you like a human, and lives right on your phone. Here's Nemo AI."

*(Swap in your real name and keep the whole intro under ~15 seconds.)*

---

## 0:20 – 0:40 · Splash → Sign up

**On screen:** From the splash, tap **Get started** → sign-up form → fill Name, Email, Password → tap **Create account**.

**Voiceover:**
> "It opens with a calm, premium feel. I'll create a new account — everything is private and stored right on the device."

---

## 0:40 – 1:40 · Financial onboarding (the smart part)

**On screen:** Multi-step onboarding. Show the **Manual / Voice** toggle at the top.
1. Toggle to **Voice** — speak one answer (e.g. your monthly income).
2. Toggle back to **Manual** and fill: full name, age range, employment, occupation, monthly income, income source, pay frequency.
3. Progress through the steps with **Continue** (shows the step counter like "3/7").
4. On the statement step, tap **Upload bank statement** → choose a PDF (or tap **Try a sample statement**), watch it process and show the extracted transactions.
5. Tap any row to correct it, then **Use this statement** → **Review uploaded statement** → **Finish setup**.

**Voiceover:**
> "Onboarding works two ways. I can just talk — 'my monthly income is eighty thousand' — or type it in. And it reads a real PDF bank statement: it pulls out every transaction, I can tap any row to fix it, and the whole thing is processed on-device. No server, no upload."

---

## 1:40 – 2:05 · Dashboard

**On screen:** The dashboard. Hover on the **Nemo mood strip** at the top (Nemo's mood + message react to your finances), then the **Safe to spend** hero card, then scroll through: quick actions, stat row, budget card, "Where your money goes" donut, "Nemo notices", "Recent activity".

**Voiceover:**
> "This is your financial workspace. Nemo reads your real numbers and changes mood — here it's calm and steady, and it tells you exactly how much is safe to spend. The donut, the budgets, the recent activity — all one glance."

---

## 2:05 – 2:45 · Money management

**On screen:** Tap **Money** in the bottom nav.
1. **Expenses** tab → tap **Add an expense** → enter an amount → category → **Save** (haptic tap + the list updates).
2. **Income** tab → **Add income**.
3. **Budgets** tab → set a **Monthly limit** on a category → **Save limit**.
4. **Goals** tab → **New savings goal** → "Emergency fund", target amount → save. Then **Add to goal** and add the full amount to trigger the **"Goal reached! 🎉"** celebration with Nemo cheering.

**Voiceover:**
> "Everything is editable. I log an expense, add income, set a budget per category, and create a savings goal. And when I hit that goal — Nemo celebrates with me. Those little moments are what make it feel alive."

---

## 2:45 – 3:25 · Nemo chat

**On screen:** Tap **Nemo** in the bottom nav. Tap a suggestion chip like **"Where does my money go?"**, then ask **"Can I afford ₹15,000?"**, then type **"Log ₹300 for coffee"** and send. Show Nemo typing + the reply. Tap the history icon to show past conversations.

**Voiceover:**
> "Now the companion. I can ask Nemo anything in plain language — 'where does my money go?', 'can I afford fifteen thousand?' — and it answers from my actual data. I can even say 'log three hundred for coffee' and it files the expense for me. Every conversation is saved in history."

---

## 3:25 – 3:50 · Notifications, settings, close

**On screen:** Tap the **bell** on the dashboard → Notifications screen (Nemo's daily notices). Then **Profile** → show settings and the **Connect Gemini** option. End on the dashboard.

**Voiceover:**
> "Nemo also sends proactive notices — what it spotted, what to watch. And in settings you can plug in your own Gemini key for richer answers. Nemo AI — a friendly, private, on-device money companion. Thanks for watching."

---

## Delivery checklist
- [ ] Export the video (1080p, MP4)
- [ ] Keep it under ~4 minutes
- [ ] Upload the APK (`NemoAI.apk`) **and** the video to the Telegram group
- [ ] Caption: name, role, one-line description, tech stack (Flutter, on-device AI, voice + PDF parsing)

---

## Quick facts to mention if asked
- **Stack:** Flutter / Dart, Material 3, Provider state, on-device AI engine (optional Gemini), `speech_to_text` for voice, `syncfusion_flutter_pdf` for statements.
- **Privacy:** all data stays on the device (SharedPreferences) — no backend.
- **Extra:** haptics, animations, empty/loading/error states, and Nemo's emotions throughout.
