# DebtCrusher — Project Plan

> AI-powered debt recovery & spending tracker for Malaysians.
> Help users escape debt, watch their spending, and build a strategy to become debt-free.

---

## 1. Problem Statement

### The Debt Trap
- Malaysian household debt-to-GDP ratio is ~82% — one of the highest in Asia
- Credit cards charge 15-18% p.a. on revolving balances — most people don't understand how compounding works against them
- Many people pay only minimum monthly, not realizing it could take **years** to clear a RM5-10K balance
- No single app connects all spending sources and gives actionable debt payoff strategies

### The Data Problem (Core Challenge)
In Malaysia, tracking actual spending is extremely fragmented:

| Source | API Available? | Reality |
|--------|---------------|---------|
| Bank accounts (Maybank, CIMB, HLB etc.) | ❌ No public API | FPX exists for payments, not data read |
| Credit card statements | ❌ No API | PDF statements only (monthly) |
| Touch 'n Go eWallet | ❌ No public API | No export feature |
| GrabPay | ❌ No public API | Transaction history in-app only |
| ShopeePay | ❌ No public API | In-app only |
| Boost | ❌ No public API | In-app only |
| Cash spending | ❌ Obviously not | Invisible unless logged manually |
| DuitNow / FPX transfers | ❌ No read API | Push-only (payment initiation) |

**Malaysia has no Open Banking regulation yet** (unlike UK's PSD2 or Singapore's SGFinDex). Banks are not required to share transaction data via APIs.

---

## 2. Possible Solutions & Workarounds

### Tier 1: Automated / Semi-Automated Data Capture

#### 2a. SMS/Push Notification Parsing (⭐ Most Promising)
- Malaysian banks send SMS/push notifications for every transaction
- Example: `CIMB: RM45.00 spent at SHELL PUCHONG on 23/02. Avail bal: RM8,955.00`
- **Solution:** Android app with `NotificationListenerService` to capture & parse bank notifications in real-time
- **iOS:** Limited — can read notifications via Shortcuts/Screen Time API workarounds, but restricted
- **Pros:** Real-time, automatic, covers bank + CC transactions
- **Cons:** Android-only (full auto), requires notification access permission, different banks have different SMS formats

#### 2b. PDF Statement Upload & OCR
- Users upload monthly CC/bank statements (PDF)
- Parse with OCR / PDF extraction (pdfplumber, Tabula, or AI vision)
- Already proven — we did this with the CIMB statement
- **Pros:** Works for all banks, accurate, covers full month
- **Cons:** Monthly only (not real-time), manual upload, password-protected PDFs

#### 2c. Bank Email Parsing
- Some banks email transaction alerts or monthly statements
- Connect via Gmail/Outlook API → auto-parse emails
- **Pros:** Automated once connected, covers statements + alerts
- **Cons:** Not all banks email alerts, privacy concerns

#### 2d. Screen Scraping (Advanced)
- Use Android Accessibility Service to read transaction screens from banking/eWallet apps
- **Pros:** Can capture ANY app's transaction data
- **Cons:** Fragile (breaks on UI updates), privacy/security concerns, may violate ToS, complex to build

### Tier 2: Manual with Smart Assistance

#### 2e. Receipt Photo Capture (AI-Powered)
- User snaps receipt photo → AI extracts merchant, amount, category, date
- Already built this flow for our Google Sheets receipt tracker
- **Pros:** Works for cash, eWallet, any payment method
- **Cons:** Manual effort (user must remember to snap)

#### 2f. Quick-Log Chat Interface
- Conversational input: "Spent RM15 at mamak lunch cash"
- AI parses natural language → structured transaction
- WhatsApp/Telegram bot interface — already in their daily app
- **Pros:** Frictionless, works everywhere, no new app needed
- **Cons:** Still manual, user might forget

#### 2g. eWallet CSV/Screenshot Parsing
- TNG/Grab/Shopee allow viewing transaction history in-app
- User screenshots transaction list → AI extracts all transactions
- **Pros:** Batch capture, covers eWallet spending
- **Cons:** Manual screenshots, different app layouts

### Tier 3: Future / Regulatory

#### 2h. Open Banking (When Available)
- Bank Negara Malaysia (BNM) is exploring Open Banking framework
- When live, apps can read bank data with user consent via API
- **Timeline:** Unknown — possibly 2026-2028
- **Prep:** Build API integration layer now, plug in when available

#### 2i. Partnership with Banks/Fintech
- Partner with banks for data access (commercial agreement)
- Or integrate with existing PFM apps that already have bank connections
- **Examples:** BigPay (has spending data), RinggitPlus API

### Recommended Approach: Hybrid Multi-Source
```
Primary:    SMS/Notification parsing (auto, real-time)
Secondary:  PDF statement upload (monthly reconciliation)
Tertiary:   Receipt photo + Quick-log chat (cash/gaps)
Future:     Open Banking API (when available)
```

---

## 3. Product Vision

### Core Features

#### 📊 Dashboard
- Total debt overview (all cards, loans, BNPL)
- Monthly spending breakdown by category
- Debt payoff progress bar & projected debt-free date
- Monthly savings vs spending trend
- "Danger zone" alerts (approaching credit limit, unusual spending spike)

#### 💳 Debt Manager
- Add all debts: credit cards, personal loans, BNPL (GXBank FlexiCredit, Atome, etc.)
- Track: balance, interest/profit rate, minimum payment, instalment plans
- **Payoff Strategy Engine:**
  - Avalanche method (highest interest first) — mathematically optimal
  - Snowball method (smallest balance first) — psychologically motivating
  - Custom hybrid
  - Show: total interest saved, months to debt-free, monthly payment required
- Simulate: "What if I pay RM500 extra?" / "What if I take a balance transfer?"

#### 📱 Spending Tracker
- Auto-capture via notification parsing
- Manual quick-log (chat-style)
- Receipt photo upload
- PDF statement import
- Category auto-tagging (AI-powered)
- Budget setting per category with alerts

#### 🔔 Smart Alerts
- "You've spent RM500 on food this week — RM200 over budget"
- "CC payment due in 3 days — RM2,011 minimum"
- "You've been charged RM67 in profit this month — paying RM500 extra would save RM120 over 6 months"
- "🎉 You've paid off 25% of your CIMB balance!"
- Weekly spending summary every Sunday
- Monthly debt progress report

#### 🤖 AI Financial Advisor
- Chat interface for financial questions
- "Should I take this balance transfer offer?"
- "Can I afford to buy this RM2,000 item?"
- "How do I split my RM7,000 salary optimally?"
- Personalized advice based on actual spending patterns

#### 📈 Performance & Gamification
- Streak tracking (days without unnecessary spending)
- Monthly "grade" (A-F based on budget adherence)
- Milestones: "First RM1,000 paid off!", "50% debt cleared!"
- Leaderboard (anonymous, opt-in) — social motivation
- Share achievement cards on social media

---

## 4. Technical Architecture

### MVP Stack (Phase 1)
```
┌─────────────────────────────────────────────┐
│                  Frontend                     │
│  Mobile: React Native / Flutter              │
│  Web Dashboard: Next.js                       │
├─────────────────────────────────────────────┤
│                  Backend                      │
│  API: Node.js (Express) or Python (FastAPI)  │
│  AI: GPT-4.1 nano / local LLM               │
│  OCR: pdfplumber + Vision API                │
├─────────────────────────────────────────────┤
│                 Database                      │
│  PostgreSQL (transactions, debts)            │
│  Redis (caching, rate limiting)              │
├─────────────────────────────────────────────┤
│               Infrastructure                  │
│  Hetzner VPS (RM30-60/month)                 │
│  or Vercel (frontend) + Railway (backend)    │
└─────────────────────────────────────────────┘
```

### Data Flow
```
Bank SMS ──┐
PDF Upload ─┤
Receipt Pic ─┼──→ Parser Engine ──→ Categorizer (AI) ──→ Database
Chat Log ───┤                                              │
eWallet SS ─┘                                              ▼
                                                    Dashboard + Alerts
                                                           │
                                                           ▼
                                                    Debt Strategy Engine
                                                    (Avalanche/Snowball)
```

### Key Technical Decisions to Make
| Decision | Options | Leaning |
|----------|---------|---------|
| Mobile framework | React Native vs Flutter | Flutter (already know it) |
| Backend | Node.js vs Python FastAPI | Python (AI/ML ecosystem) |
| Database | PostgreSQL vs Supabase | Supabase (faster MVP, built-in auth) |
| AI provider | OpenAI vs local LLM | OpenAI (GPT-4.1 nano for cost) |
| Notification parsing | Android-only vs cross-platform | Android first (80%+ MY market) |
| Hosting | Hetzner vs Vercel+Railway | Vercel + Supabase (free tier MVP) |

---

## 5. Monetization

| Model | Details | Target |
|-------|---------|--------|
| **Freemium** | Basic tracking + 1 debt account free | Mass adoption |
| **Premium** | RM9.90/month — unlimited debts, AI advisor, advanced analytics, PDF import | Power users |
| **Referral fees** | Recommend balance transfer / consolidation products → earn referral | Banks/fintech |
| **Financial product marketplace** | Show relevant BT offers, debt consolidation loans, savings accounts | Commission |
| **Enterprise/B2B** | White-label for banks' own customers | Banks, HR depts |

---

## 6. Target Market

- **Primary:** Malaysian millennials/Gen-Z with credit card debt (est. 3-5M people)
- **Secondary:** Anyone with multiple debts (personal loan, BNPL, car loan)
- **Tertiary:** Financial-conscious users who want spending visibility

### Why Malaysia First?
- Personal pain point (we're building what we need)
- High household debt ratio
- No dominant PFM app in the market
- Large smartphone penetration (~95%)
- Malay + English bilingual opportunity
- Expandable to SEA (Indonesia, Philippines — similar problems)

---

## 7. Competitive Landscape

| App | What It Does | Gap |
|-----|-------------|-----|
| **BigPay** | Prepaid card + spending tracker | Only tracks BigPay transactions |
| **Finology** | Loan comparison, credit score | No spending tracking |
| **RinggitPlus** | Financial product comparison | No personal finance tracking |
| **Setel / TNG** | eWallet + fuel | Only their own transactions |
| **Mint (US)** | Full PFM with Open Banking | US-only, shut down 2024 |
| **YNAB** | Budget app | Manual entry, no MY bank integration, USD pricing |
| **Money Lover** | Manual expense tracker | No debt strategy, no auto-capture |

**Our edge:** Debt-focused + AI advisor + notification auto-capture + Malaysian context

---

## 8. Development Phases

### Phase 1: MVP (8-10 weeks)
**Goal:** Core debt tracking + manual spending log

- [ ] User auth (Supabase)
- [ ] Add/manage debt accounts (CC, loans, BNPL)
- [ ] Debt payoff calculator (avalanche/snowball)
- [ ] Manual transaction quick-log
- [ ] Basic spending categories
- [ ] Monthly budget setting
- [ ] Simple dashboard (total debt, monthly spend, payoff date)
- [ ] Payment reminders (push notification)
- [ ] Web app (Next.js)

### Phase 2: Smart Capture (6-8 weeks)
**Goal:** Reduce manual effort

- [ ] PDF statement parser (upload → auto-extract transactions)
- [ ] Receipt photo capture (AI vision → structured data)
- [ ] Android notification capture (bank SMS parsing)
- [ ] AI auto-categorization
- [ ] eWallet screenshot parser

### Phase 3: Intelligence (6-8 weeks)
**Goal:** AI-powered insights

- [ ] AI financial advisor chat
- [ ] Smart alerts (overspending, payment due, progress milestones)
- [ ] "What if" simulator (extra payments, balance transfer, new loan)
- [ ] Weekly/monthly performance reports
- [ ] Spending pattern analysis & recommendations

### Phase 4: Growth (Ongoing)
**Goal:** Scale & monetize

- [ ] Mobile app (Flutter — Android first)
- [ ] Premium subscription
- [ ] Financial product recommendations (BT, consolidation)
- [ ] Gamification (streaks, achievements, leaderboard)
- [ ] Bilingual (BM + EN)
- [ ] Open Banking integration (when available)
- [ ] Expand to Indonesia/Philippines

---

## 9. Risks & Mitigations

| Risk | Impact | Mitigation |
|------|--------|-----------|
| Users won't log transactions manually | High | SMS auto-capture as primary; make manual logging < 5 seconds |
| Bank notification format changes | Medium | Regex patterns per bank; AI fallback parser; community-maintained patterns |
| Privacy concerns (reading notifications) | High | On-device processing only; no raw data leaves phone; clear privacy policy |
| No Open Banking in Malaysia | Medium | Workarounds above; position for when regulation arrives |
| Competition from banks' own apps | Medium | Banks won't build cross-bank views; our value is aggregation |
| User churn after debt is paid | Medium | Expand to general PFM; savings goals; wealth building |

---

## 10. Success Metrics

| Metric | Phase 1 Target | Phase 2 Target |
|--------|---------------|---------------|
| Registered users | 500 | 5,000 |
| Monthly active users | 200 | 2,000 |
| Avg debt tracked/user | RM8,000 | RM12,000 |
| Users who reduce debt by 20%+ in 6 months | 30% | 50% |
| Premium conversion | — | 5% |
| NPS score | 40+ | 50+ |

---

## 11. Name Ideas

| Name | Vibe | Domain |
|------|------|--------|
| **DebtCrusher** | Aggressive, motivating | debtcrusher.my |
| **Hutang.io** | Direct (hutang = debt in BM) | hutang.io |
| **ClearPath** | Positive, forward-looking | clearpath.my |
| **BebashHutang** | BM-first (bebas hutang = debt-free) | bebashutang.my |
| **RinggitFree** | Catchy, aspirational | ringgitfree.my |
| **PayOff.my** | Action-oriented | payoff.my |

---

## 12. Immediate Next Steps

1. ~~Create GitHub repo~~ ✅
2. Validate the notification parsing approach — build Android PoC
3. Design database schema (users, debts, transactions, categories, budgets)
4. Wireframe the dashboard UI
5. Build MVP backend (FastAPI + Supabase)
6. Test PDF parser with multiple bank statement formats (CIMB done, need Maybank, HLB, RHB)
7. Set up landing page for early signups

---

*Created: 23 Feb 2026*
*Author: Nazmi Nordin + Nazbot 🤖*
*Status: Planning*
