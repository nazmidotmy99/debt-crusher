# 💪 DebtCrusher

> AI-powered debt recovery & spending tracker for Malaysians.

## Features
- 📊 Debt dashboard with payoff projections
- 💳 Avalanche/Snowball debt payoff strategies
- 📱 Auto SMS transaction parsing (Malaysian banks)
- 📸 Receipt photo scanning
- 🤖 AI spending categorization
- 🔔 Smart alerts & payment reminders
- 🏆 Gamification (streaks, achievements)
- 🇲🇾 Bilingual (EN + BM)

## Tech Stack
- **Mobile:** Flutter (Android + iOS)
- **Backend:** Supabase (PostgreSQL + Auth + Storage)
- **AI:** GPT-4.1 nano for categorization
- **SMS Parsing:** Android Telephony API + regex patterns

## Project Structure
```
debt-crusher/
├── docs/                  # GitHub Pages wireframe
├── lib/
│   ├── config/           # Theme, router, Supabase config
│   ├── models/           # Data models (Debt, Transaction)
│   ├── services/         # SMS parser, Supabase service
│   ├── screens/          # UI screens
│   └── main.dart         # Entry point
├── supabase/
│   └── migrations/       # Database schema
├── PROJECT_PLAN.md       # Full project plan
└── MARKET_RESEARCH.md    # Competitive analysis
```

## Getting Started

### Prerequisites
- Flutter SDK >= 3.2.0
- Supabase account (free tier)
- Android Studio / VS Code

### Setup
```bash
# Clone
git clone https://github.com/nazmidotmy99/debt-crusher.git
cd debt-crusher

# Create Supabase config
cp lib/config/supabase_config.dart.example lib/config/supabase_config.dart
# Edit with your Supabase URL and anon key

# Install dependencies
flutter pub get

# Run
flutter run
```

## Wireframe
🔗 [Live Wireframe](https://nazmidotmy99.github.io/debt-crusher/)

## License
MIT
