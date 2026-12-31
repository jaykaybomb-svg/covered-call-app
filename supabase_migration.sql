-- ============================================================================
-- Covered Call Tracker v2.0 (국장 커버드콜 자금 A·B 분리 & 대출/재매수 통합 장부)
-- Supabase DB 마이그레이션 SQL (기존 테이블 데이터 100% 보존)
-- ============================================================================

-- 1. 일별 시세 테이블(daily_prices)에 시초가(open_price), 12시 가격(noon_price), 조회 시점(price_slot) 추가
ALTER TABLE daily_prices ADD COLUMN IF NOT EXISTS open_price numeric DEFAULT 0;
ALTER TABLE daily_prices ADD COLUMN IF NOT EXISTS noon_price numeric DEFAULT 0;
ALTER TABLE daily_prices ADD COLUMN IF NOT EXISTS price_slot text DEFAULT 'CLOSE';

-- 2. 매매 원장(transactions)에 자금 구분(fund_id), 수수료(fee), 혼합매수 원금(principal_mixed_amount), 대출연결(loan_id/loan_name), 포지션구분(position_source), 분배금출처(div_allocations) 추가
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS fund_id text DEFAULT 'A';
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS fee numeric DEFAULT 0;
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS principal_mixed_amount numeric DEFAULT 0;
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS loan_id bigint;
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS loan_name text DEFAULT '';
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS position_source text DEFAULT 'REGULAR';
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS div_allocations jsonb DEFAULT '[]'::jsonb;

-- 3. 분배금 원장(dividends)에 자금 구분(fund_id), 단계(stage), 세전금액(gross_amount), 세금(tax_amount), 확정기준일(record_date), 포지션구분(position_source), 대출연결(loan_id/loan_name) 추가
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS fund_id text DEFAULT 'A';
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS stage text DEFAULT 'RECEIVED';
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS gross_amount numeric DEFAULT 0;
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS tax_amount numeric DEFAULT 0;
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS record_date date;
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS position_source text DEFAULT 'REGULAR';
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS loan_id bigint;
ALTER TABLE dividends ADD COLUMN IF NOT EXISTS loan_name text DEFAULT '';

-- 4. 현금·이체 장부(cash_ledger) 신규 테이블 생성
CREATE TABLE IF NOT EXISTS cash_ledger (
  id bigint PRIMARY KEY,
  fund_id text NOT NULL DEFAULT 'A',
  flow_type text NOT NULL, -- DEPOSIT, WITHDRAW_DIV, WITHDRAW_PRIN, TRANSFER_IN, TRANSFER_OUT, INTEREST_PAY, LOAN_IN, LOAN_REPAY
  bucket text NOT NULL DEFAULT 'PRINCIPAL', -- PRINCIPAL(원금 예수금) 또는 DIVIDEND(미사용 분배금 바구니)
  amount numeric NOT NULL DEFAULT 0,
  flow_date date NOT NULL,
  memo text,
  div_allocations jsonb DEFAULT '[]'::jsonb,
  created_at timestamptz DEFAULT now()
);
ALTER TABLE cash_ledger ADD COLUMN IF NOT EXISTS div_allocations jsonb DEFAULT '[]'::jsonb;

-- 5. 대출 원장(loans) 신규 테이블 생성 (담보비율 및 만기·연장신청 알림 컬럼 포함)
CREATE TABLE IF NOT EXISTS loans (
  id bigint PRIMARY KEY,
  fund_id text NOT NULL DEFAULT 'A',
  loan_name text NOT NULL,
  loan_type text NOT NULL DEFAULT 'COLLATERAL', -- COLLATERAL(담보대출), CREDIT(신용융자), MINUS(마이너스/신용)
  principal_balance numeric NOT NULL DEFAULT 0,
  interest_rate numeric NOT NULL DEFAULT 5.0,
  pay_day integer NOT NULL DEFAULT 25,
  maturity_date date,
  required_collateral_ratio numeric NOT NULL DEFAULT 140,
  collateral_mode text NOT NULL DEFAULT 'FUND_ALL', -- FUND_ALL, LINKED_ONLY, ALL_ACCOUNTS, MANUAL
  manual_collateral_value numeric DEFAULT 0,
  collateral_eval_pct numeric NOT NULL DEFAULT 100,
  apply_alert_days integer NOT NULL DEFAULT 30,
  maturity_alert_days integer NOT NULL DEFAULT 7,
  renewal_status text NOT NULL DEFAULT 'NONE', -- NONE, APPLIED, EXTENDED
  renewal_applied_date date,
  created_at timestamptz DEFAULT now()
);
ALTER TABLE loans ADD COLUMN IF NOT EXISTS loan_type text DEFAULT 'COLLATERAL';
ALTER TABLE loans ADD COLUMN IF NOT EXISTS required_collateral_ratio numeric DEFAULT 140;
ALTER TABLE loans ADD COLUMN IF NOT EXISTS collateral_mode text DEFAULT 'FUND_ALL';
ALTER TABLE loans ADD COLUMN IF NOT EXISTS manual_collateral_value numeric DEFAULT 0;
ALTER TABLE loans ADD COLUMN IF NOT EXISTS collateral_eval_pct numeric DEFAULT 100;
ALTER TABLE loans ADD COLUMN IF NOT EXISTS apply_alert_days integer DEFAULT 30;
ALTER TABLE loans ADD COLUMN IF NOT EXISTS maturity_alert_days integer DEFAULT 7;
ALTER TABLE loans ADD COLUMN IF NOT EXISTS renewal_status text DEFAULT 'NONE';
ALTER TABLE loans ADD COLUMN IF NOT EXISTS renewal_applied_date date;
