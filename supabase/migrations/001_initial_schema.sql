-- DebtCrusher Database Schema
-- Supabase (PostgreSQL)

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- USERS (extends Supabase auth.users)
-- ============================================
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT,
  monthly_income DECIMAL(12,2),
  currency TEXT DEFAULT 'MYR',
  language TEXT DEFAULT 'en' CHECK (language IN ('en', 'ms')),
  dark_mode BOOLEAN DEFAULT true,
  onboarding_completed BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Auto-create profile on user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name)
  VALUES (NEW.id, NEW.raw_user_meta_data->>'display_name');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- DEBTS
-- ============================================
CREATE TABLE public.debts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL, -- e.g., "CIMB Credit Card"
  debt_type TEXT NOT NULL CHECK (debt_type IN (
    'credit_card', 'personal_loan', 'ptptn', 'hire_purchase',
    'bnpl', 'asb_loan', 'housing_loan', 'other'
  )),
  original_amount DECIMAL(12,2), -- original loan/credit amount
  current_balance DECIMAL(12,2) NOT NULL,
  interest_rate DECIMAL(5,2) NOT NULL, -- annual % (e.g., 18.00)
  interest_type TEXT DEFAULT 'conventional' CHECK (interest_type IN ('conventional', 'islamic')),
  minimum_payment DECIMAL(12,2),
  monthly_instalment DECIMAL(12,2), -- for fixed instalment debts
  due_day INTEGER CHECK (due_day BETWEEN 1 AND 31), -- day of month payment is due
  start_date DATE,
  expected_end_date DATE,
  is_active BOOLEAN DEFAULT true,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_debts_user ON public.debts(user_id);

-- ============================================
-- DEBT PAYMENTS (track payments made towards debts)
-- ============================================
CREATE TABLE public.debt_payments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  debt_id UUID NOT NULL REFERENCES public.debts(id) ON DELETE CASCADE,
  amount DECIMAL(12,2) NOT NULL,
  payment_date DATE NOT NULL,
  payment_type TEXT DEFAULT 'regular' CHECK (payment_type IN ('regular', 'extra', 'minimum', 'full')),
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_debt_payments_debt ON public.debt_payments(debt_id);
CREATE INDEX idx_debt_payments_user ON public.debt_payments(user_id);

-- ============================================
-- CATEGORIES
-- ============================================
CREATE TABLE public.categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE, -- NULL = system default
  name TEXT NOT NULL,
  name_ms TEXT, -- Bahasa Malaysia name
  icon TEXT, -- emoji or icon name
  color TEXT, -- hex color
  is_default BOOLEAN DEFAULT false,
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Default categories
INSERT INTO public.categories (name, name_ms, icon, color, is_default, sort_order) VALUES
  ('Food & Drinks', 'Makanan & Minuman', '🍜', '#FF6B6B', true, 1),
  ('Transport', 'Pengangkutan', '🚗', '#4ECDC4', true, 2),
  ('Groceries', 'Barangan Runcit', '🛒', '#45B7D1', true, 3),
  ('Bills & Utilities', 'Bil & Utiliti', '💡', '#96CEB4', true, 4),
  ('Shopping', 'Belanja', '🛍️', '#FFEAA7', true, 5),
  ('Entertainment', 'Hiburan', '🎬', '#DDA0DD', true, 6),
  ('Health', 'Kesihatan', '🏥', '#98D8C8', true, 7),
  ('Education', 'Pendidikan', '📚', '#F7DC6F', true, 8),
  ('Fuel', 'Minyak', '⛽', '#E67E22', true, 9),
  ('E-wallet Top-up', 'Isi Semula E-wallet', '📱', '#3498DB', true, 10),
  ('Transfer', 'Pindahan', '💸', '#9B59B6', true, 11),
  ('Subscription', 'Langganan', '🔄', '#1ABC9C', true, 12),
  ('Insurance', 'Insurans', '🛡️', '#34495E', true, 13),
  ('Charity/Zakat', 'Sedekah/Zakat', '🤲', '#27AE60', true, 14),
  ('Other', 'Lain-lain', '📌', '#95A5A6', true, 15);

-- ============================================
-- TRANSACTIONS (spending)
-- ============================================
CREATE TABLE public.transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount DECIMAL(12,2) NOT NULL,
  transaction_type TEXT DEFAULT 'expense' CHECK (transaction_type IN ('expense', 'income', 'transfer')),
  category_id UUID REFERENCES public.categories(id),
  merchant TEXT, -- e.g., "SHELL PUCHONG", "GRABFOOD"
  description TEXT,
  transaction_date DATE NOT NULL,
  transaction_time TIME,
  
  -- Source tracking
  source TEXT DEFAULT 'manual' CHECK (source IN ('manual', 'sms', 'receipt', 'pdf_import', 'email', 'screenshot')),
  source_raw TEXT, -- original SMS text or OCR output
  
  -- Payment method
  payment_method TEXT CHECK (payment_method IN ('cash', 'credit_card', 'debit_card', 'ewallet_tng', 'ewallet_grab', 'ewallet_boost', 'ewallet_shopee', 'bank_transfer', 'other')),
  
  -- Link to debt (if paid by CC)
  debt_id UUID REFERENCES public.debts(id),
  
  -- AI categorization confidence
  ai_category_confidence DECIMAL(3,2), -- 0.00 to 1.00
  ai_verified BOOLEAN DEFAULT false, -- user confirmed the AI category
  
  is_recurring BOOLEAN DEFAULT false,
  tags TEXT[], -- array of tags
  
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_transactions_user ON public.transactions(user_id);
CREATE INDEX idx_transactions_date ON public.transactions(transaction_date DESC);
CREATE INDEX idx_transactions_category ON public.transactions(category_id);
CREATE INDEX idx_transactions_source ON public.transactions(source);

-- ============================================
-- BUDGETS
-- ============================================
CREATE TABLE public.budgets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  category_id UUID REFERENCES public.categories(id),
  monthly_limit DECIMAL(12,2) NOT NULL,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, category_id)
);

-- ============================================
-- SMS PATTERNS (for bank SMS parsing)
-- ============================================
CREATE TABLE public.sms_patterns (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  bank_name TEXT NOT NULL, -- e.g., "CIMB", "Maybank", "HLB"
  pattern_regex TEXT NOT NULL, -- regex to match SMS
  amount_group INTEGER NOT NULL, -- regex group number for amount
  merchant_group INTEGER, -- regex group for merchant name
  date_group INTEGER, -- regex group for date
  transaction_type TEXT DEFAULT 'debit', -- debit or credit
  sample_sms TEXT, -- example SMS for testing
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Malaysian bank SMS patterns
INSERT INTO public.sms_patterns (bank_name, pattern_regex, amount_group, merchant_group, date_group, transaction_type, sample_sms) VALUES
  ('CIMB', 'CIMB:.*debited\s+RM([\d,]+\.?\d*)\s+on\s+(\d{2}/\d{2}/\d{2,4})\s+at\s+(.+)', 1, 3, 2, 'debit', 'CIMB: Your a/c *1234 has been debited RM25.50 on 24/02/26 at PETRONAS'),
  ('CIMB', 'RM([\d,]+\.?\d*)\s+was charged to your CIMB.*card.*at\s+(.+)\s+on\s+(\d{2}/\d{2}/\d{4})', 1, 2, 3, 'debit', 'RM50.00 was charged to your CIMB credit card ending 1234 at GRABFOOD on 24/02/2026'),
  ('Maybank', 'RM([\d,]+\.?\d*)\s+was charged to your Maybank.*card.*at\s+(.+)\s+on\s+(\d{2}/\d{2}/\d{4})', 1, 2, 3, 'debit', 'RM50.00 was charged to your Maybank credit card ending 1234 at GRABFOOD on 24/02/2026'),
  ('Maybank', 'Maybank:.*RM([\d,]+\.?\d*)\s+debited from\s+.*on\s+(\d{2}/\d{2}/\d{2,4})', 1, NULL, 2, 'debit', 'Maybank: RM120.00 debited from a/c *5678 on 24/02/2026'),
  ('HLB', 'HLB:?\s*RM([\d,]+\.?\d*)\s+deducted from.*ending\s+(\d+)', 1, NULL, NULL, 'debit', 'HLB: RM45.00 deducted from your a/c ending 3456'),
  ('Public Bank', 'PBB:?\s*Card ending\s+\d+\s+RM([\d,]+\.?\d*)\s+(.+)\s+(\d{2}-\w{3}-\d{2})', 1, 2, 3, 'debit', 'PBB: Card ending 5678 RM120.00 AEON 24-FEB-26'),
  ('RHB', 'RHB Alert:?\s*RM([\d,]+\.?\d*)\s+debit from.*on\s+(\d{2}/\d{2}/\d{4})', 1, NULL, 2, 'debit', 'RHB Alert: RM30.00 debit from a/c *9012 on 24/02/2026'),
  ('AmBank', 'AmBank:?\s*RM([\d,]+\.?\d*)\s+charged to.*card.*at\s+(.+)', 1, 2, NULL, 'debit', 'AmBank: RM85.00 charged to your credit card at WATSON'),
  ('Bank Islam', 'Bank Islam:?\s*RM([\d,]+\.?\d*)\s+.*deducted', 1, NULL, NULL, 'debit', 'Bank Islam: RM200.00 has been deducted from your account'),
  ('Bank Rakyat', 'Bank Rakyat:?\s*RM([\d,]+\.?\d*)\s+.*debit', 1, NULL, NULL, 'debit', 'Bank Rakyat: RM50.00 debit transaction from your account');

-- ============================================
-- ALERTS / NOTIFICATIONS
-- ============================================
CREATE TABLE public.alerts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  alert_type TEXT NOT NULL CHECK (alert_type IN (
    'payment_due', 'overspending', 'milestone', 'weekly_summary',
    'monthly_report', 'tip', 'streak'
  )),
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  is_read BOOLEAN DEFAULT false,
  scheduled_for TIMESTAMPTZ,
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_alerts_user ON public.alerts(user_id);

-- ============================================
-- STREAKS & ACHIEVEMENTS (gamification)
-- ============================================
CREATE TABLE public.achievements (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  achievement_type TEXT NOT NULL, -- e.g., 'first_log', 'week_streak', 'debt_25_percent'
  title TEXT NOT NULL,
  description TEXT,
  icon TEXT,
  unlocked_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE public.streaks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  streak_type TEXT NOT NULL, -- 'daily_log', 'under_budget', 'no_impulse'
  current_count INTEGER DEFAULT 0,
  best_count INTEGER DEFAULT 0,
  last_activity_date DATE,
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, streak_type)
);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.debts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.debt_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.streaks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

-- Users can only access their own data
CREATE POLICY "Users can view own profile" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can update own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can CRUD own debts" ON public.debts FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "Users can CRUD own debt_payments" ON public.debt_payments FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "Users can CRUD own transactions" ON public.transactions FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "Users can CRUD own budgets" ON public.budgets FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "Users can CRUD own alerts" ON public.alerts FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "Users can CRUD own achievements" ON public.achievements FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "Users can CRUD own streaks" ON public.streaks FOR ALL USING (auth.uid() = user_id);

-- Categories: users see defaults + their own
CREATE POLICY "Users can view default categories" ON public.categories FOR SELECT USING (is_default = true OR user_id = auth.uid());
CREATE POLICY "Users can create own categories" ON public.categories FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own categories" ON public.categories FOR UPDATE USING (auth.uid() = user_id);

-- SMS patterns are public (read-only)
CREATE POLICY "Anyone can read SMS patterns" ON public.sms_patterns FOR SELECT USING (true);

-- ============================================
-- USEFUL VIEWS
-- ============================================

-- Monthly spending by category
CREATE OR REPLACE VIEW public.monthly_spending AS
SELECT 
  t.user_id,
  DATE_TRUNC('month', t.transaction_date) AS month,
  c.name AS category_name,
  c.icon AS category_icon,
  SUM(t.amount) AS total_amount,
  COUNT(*) AS transaction_count
FROM public.transactions t
LEFT JOIN public.categories c ON t.category_id = c.id
WHERE t.transaction_type = 'expense'
GROUP BY t.user_id, DATE_TRUNC('month', t.transaction_date), c.name, c.icon
ORDER BY total_amount DESC;

-- Debt summary with payoff projections
CREATE OR REPLACE VIEW public.debt_summary AS
SELECT 
  d.user_id,
  d.id AS debt_id,
  d.name,
  d.debt_type,
  d.current_balance,
  d.interest_rate,
  d.minimum_payment,
  d.due_day,
  d.is_active,
  COALESCE(SUM(dp.amount), 0) AS total_paid,
  d.original_amount - d.current_balance AS amount_paid_off,
  CASE WHEN d.original_amount > 0 
    THEN ROUND(((d.original_amount - d.current_balance) / d.original_amount * 100)::numeric, 1)
    ELSE 0 
  END AS payoff_percentage
FROM public.debts d
LEFT JOIN public.debt_payments dp ON d.id = dp.debt_id
WHERE d.is_active = true
GROUP BY d.id;
