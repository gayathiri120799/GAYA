-- =============================================================================
-- Bank Bridge India — Idempotent Seed Script
-- Synchronized directly from index.html & BANK_APPLICATION_REDIRECTS.md
-- Run AFTER 202612220001_mobile_app_schema.sql in Supabase SQL Editor.
-- =============================================================================

begin;

-- -----------------------------------------------------------------------------
-- 1. Public Sector Banks (7) & Private Sector Banks (6)
-- -----------------------------------------------------------------------------
insert into public.banks (
  slug, name, category, official_website, loan_application_url,
  rate_home, rate_personal, rate_education, rate_agriculture,
  rate_vehicle, rate_business, rate_gold, is_featured, active, description
)
values
  -- Public Sector Banks
  ('sbi', 'State Bank of India', 'public', 'https://sbi.co.in/', 'https://sbi.bank.in/web/personal-banking/loans/personal-loans',
    7.50, 10.50, 7.00, 8.00, 8.70, 10.50, 9.00, true, true, 'India''s largest public sector bank offering retail, agricultural, and digital banking services nationwide.'),
  ('bob', 'Bank of Baroda', 'public', 'https://bankofbaroda.bank.in/', null,
    7.50, 11.00, 8.00, 8.00, 9.00, 10.50, 9.00, true, true, 'Major public sector bank with extensive domestic and international banking services.'),
  ('boi', 'Bank of India', 'public', 'https://bankofindia.co.in/', null,
    7.50, 11.00, 8.00, 8.00, 9.00, 10.50, 9.00, false, true, 'Public sector bank providing personal, housing, education, MSME, and agri loans.'),
  ('canara', 'Canara Bank', 'public', 'https://canarabank.com/', 'https://canarites.canarabank.bank.in/PrefilledAppRetail/LoginPage.aspx',
    7.50, 10.50, 7.00, 8.00, 7.50, 9.00, 9.00, true, true, 'Public sector bank known for competitive education, vehicle, and home loan offerings.'),
  ('indian-bank', 'Indian Bank', 'public', 'https://www.indianbank.in/', 'https://apps.indianbank.in/ibapps/',
    7.50, 11.00, 7.50, 8.00, 8.00, 9.50, 8.50, true, true, 'Chennai-headquartered public sector bank with strong southern India and digital presence.'),
  ('pnb', 'Punjab National Bank', 'public', 'https://www.pnbindia.in/', null,
    7.50, 10.50, 8.00, 8.00, 8.00, 9.50, 9.00, false, true, 'One of India''s oldest public sector banks with nationwide retail and rural reach.'),
  ('union-bank', 'Union Bank of India', 'public', 'https://www.unionbankofindia.co.in/', 'https://www.unionbankofindia.bank.in/en/listing/online-loan-application',
    7.50, 10.50, 8.00, 8.00, 8.00, 9.50, 9.00, false, true, 'Public sector bank offering streamlined online loan application portals and retail banking.'),

  -- Private Sector Banks
  ('hdfc', 'HDFC Bank', 'private', 'https://www.hdfcbank.com/', 'https://applyonline.hdfcbank.com/personal-loans.html',
    8.00, 10.50, 9.00, 9.00, 8.50, 11.00, 10.75, true, true, 'Leading Indian private sector bank offering fast digital personal, home, and vehicle loans.'),
  ('icici', 'ICICI Bank', 'private', 'https://www.icici.bank.in/', 'https://www.icici.bank.in/personal-banking/loans/personal-loan/application-process',
    8.50, 10.50, 9.00, 9.00, 8.50, 11.00, 10.75, true, true, 'Major private sector bank with comprehensive internet banking and loan products.'),
  ('axis', 'Axis Bank', 'private', 'https://www.axisbank.com/', 'https://www.axis.bank.in/loans/personal-loan',
    8.00, 10.50, 9.00, 9.00, 8.50, 11.00, 10.75, false, true, 'Private sector bank serving salaried, self-employed, and enterprise customers across India.'),
  ('kotak', 'Kotak Mahindra Bank', 'private', 'https://www.kotak.com/', null,
    8.50, 10.75, 9.25, 9.25, 8.75, 11.25, 11.00, false, true, 'Private sector bank offering flexible retail loans, savings accounts, and digital banking.'),
  ('indusind', 'IndusInd Bank', 'private', 'https://www.indusind.com/', null,
    8.75, 11.00, 9.50, 9.50, 9.00, 11.50, 11.25, false, true, 'Private sector bank offering vehicle, personal, business, and microfinance lending.'),
  ('idfc-first', 'IDFC FIRST Bank', 'private', 'https://www.idfcfirstbank.com/', null,
    8.00, 10.75, 9.00, 9.00, 8.75, 11.00, 11.00, false, true, 'Modern private sector bank focused on transparent digital lending and customer-first banking.')
on conflict (slug) do update set
  name = excluded.name,
  category = excluded.category,
  official_website = excluded.official_website,
  loan_application_url = excluded.loan_application_url,
  rate_home = excluded.rate_home,
  rate_personal = excluded.rate_personal,
  rate_education = excluded.rate_education,
  rate_agriculture = excluded.rate_agriculture,
  rate_vehicle = excluded.rate_vehicle,
  rate_business = excluded.rate_business,
  rate_gold = excluded.rate_gold,
  is_featured = excluded.is_featured,
  description = excluded.description,
  active = true;

-- -----------------------------------------------------------------------------
-- 2. Regional Rural Banks (ALL 33 records from index.html across 28 states + J&K)
-- -----------------------------------------------------------------------------
insert into public.regional_rural_banks (name, state, official_website, is_active)
values
  ('Tamil Nadu Grama Bank', 'Tamil Nadu', 'https://tngb.bank.in/', true),
  ('Karnataka Gramin Bank', 'Karnataka', 'https://karnatakagb.bank.in/', true),
  ('Kerala Gramin Bank', 'Kerala', 'https://keralagbank.com/', true),
  ('Andhra Pradesh Grameena Vikas Bank', 'Andhra Pradesh', 'https://apgvbank.in/', true),
  ('Andhra Pragathi Grameena Bank', 'Andhra Pradesh', 'https://www.apgb.in/', true),
  ('Telangana Grameena Bank', 'Telangana', 'https://tgb.bank.in/', true),
  ('Maharashtra Gramin Bank', 'Maharashtra', 'https://mahagramin.in/', true),
  ('Vidarbha Konkan Gramin Bank', 'Maharashtra', 'https://www.vkgb.co.in/', true),
  ('Gujarat Gramin Bank', 'Gujarat', 'https://www.ggb.bank.in/', true),
  ('Rajasthan Marudhara Gramin Bank', 'Rajasthan', 'https://rmgb.in/', true),
  ('Aryavart Bank', 'Uttar Pradesh', 'https://www.aryavart-rrb.com/', true),
  ('Baroda Uttar Pradesh Gramin Bank', 'Uttar Pradesh', 'https://barodaupbank.in/', true),
  ('Punjab Gramin Bank', 'Punjab', 'https://www.pgb.org.in/', true),
  ('Sarva Haryana Gramin Bank', 'Haryana', 'https://www.shgb.bank.in/', true),
  ('Bangiya Gramin Vikash Bank', 'West Bengal', 'https://www.bgvb.in/', true),
  ('Utkal Grameen Bank', 'Odisha', 'https://www.ugb.co.in/', true),
  ('Dakshin Bihar Gramin Bank', 'Bihar', 'https://dbgb.bank.in/', true),
  ('Uttar Bihar Gramin Bank', 'Bihar', 'https://ubgb.in/', true),
  ('Jharkhand Rajya Gramin Bank', 'Jharkhand', 'https://www.jrgb.in/', true),
  ('Chhattisgarh Gramin Bank', 'Chhattisgarh', 'https://cgbank.in/', true),
  ('Madhya Pradesh Gramin Bank', 'Madhya Pradesh', 'https://www.mpgb.co.in/', true),
  ('Goa Gramin Bank', 'Goa', 'https://www.goagraminbank.com/', true),
  ('Uttarakhand Gramin Bank', 'Uttarakhand', 'https://www.uttarakhandgraminbank.com/', true),
  ('Himachal Pradesh Gramin Bank', 'Himachal Pradesh', 'https://hpgb.in/', true),
  ('Jammu and Kashmir Grameen Bank', 'Jammu and Kashmir', 'https://www.jkgb.in/', true),
  ('Assam Gramin Vikash Bank', 'Assam', 'https://agvb.bank.in/', true),
  ('Arunachal Pradesh Rural Bank', 'Arunachal Pradesh', 'https://apruralbank.co.in/', true),
  ('Manipur Rural Bank', 'Manipur', 'https://manipurruralbank.com/', true),
  ('Meghalaya Rural Bank', 'Meghalaya', 'https://meghalayarrb.co.in/', true),
  ('Mizoram Rural Bank', 'Mizoram', 'https://mizruralbank.in/', true),
  ('Nagaland Rural Bank', 'Nagaland', 'https://nagalandruralbank.com/', true),
  ('Tripura Gramin Bank', 'Tripura', 'https://www.tripuragraminbank.co.in/', true),
  ('Sikkim Gramin Bank', 'Sikkim', 'https://sikkimgraminbank.co.in/', true)
on conflict (name, state) do update set
  official_website = excluded.official_website,
  is_active = excluded.is_active;

-- -----------------------------------------------------------------------------
-- 3. Sample Reference Branches (replace/expand via official RBI IFSC dataset)
-- -----------------------------------------------------------------------------
insert into public.bank_branches (bank_id, bank_name, branch_name, state, district, branch_type, is_active)
select b.id, b.name, v.branch_name, v.state, v.district, v.branch_type, true
from (values
  ('State Bank of India', 'Chennai Main Branch', 'Tamil Nadu', 'Chennai', 'main'),
  ('State Bank of India', 'Coimbatore Main Branch', 'Tamil Nadu', 'Coimbatore', 'main'),
  ('State Bank of India', 'Tiruppur Main Branch', 'Tamil Nadu', 'Tiruppur', 'main'),
  ('Indian Bank', 'Chennai Corporate Office Branch', 'Tamil Nadu', 'Chennai', 'main'),
  ('Canara Bank', 'Bengaluru MG Road Branch', 'Karnataka', 'Bangalore Urban', 'main'),
  ('HDFC Bank', 'Mumbai Fort Main Branch', 'Maharashtra', 'Mumbai City', 'main'),
  ('ICICI Bank', 'New Delhi Connaught Place Branch', 'Delhi', 'New Delhi', 'main'),
  ('Bank of Baroda', 'Vadodara Main Branch', 'Gujarat', 'Vadodara', 'main'),
  ('Punjab National Bank', 'Ludhiana Main Branch', 'Punjab', 'Ludhiana', 'main'),
  ('Union Bank of India', 'Hyderabad Main Branch', 'Telangana', 'Hyderabad', 'main')
) as v(bank_name, branch_name, state, district, branch_type)
join public.banks b on b.name = v.bank_name
on conflict (bank_name, branch_name, state, district) do nothing;

-- -----------------------------------------------------------------------------
-- 4. Loan Products (indicative demo rates per bank matching index.html)
-- -----------------------------------------------------------------------------
insert into public.loan_products (bank_id, loan_type, product_name, interest_rate, max_amount, min_tenure_months, max_tenure_months, rate_source, is_demo, active)
select b.id, lp.loan_type, b.name || ' ' || lp.loan_type || ' Loan', lp.rate, lp.max_amt, 12, lp.max_tenure, 'Bank Bridge India indicative catalogue (verify on official site)', true, true
from public.banks b
cross join lateral (
  values
    ('Home', b.rate_home, 10000000::numeric, 360),
    ('Personal', b.rate_personal, 2500000::numeric, 84),
    ('Education', b.rate_education, 3000000::numeric, 180),
    ('Agriculture', b.rate_agriculture, 2000000::numeric, 120),
    ('Vehicle', b.rate_vehicle, 2500000::numeric, 84),
    ('Business', b.rate_business, 5000000::numeric, 120),
    ('Gold', b.rate_gold, 2000000::numeric, 36),
    ('Medical', b.rate_personal + 0.50, 2500000::numeric, 60),
    ('Travel', b.rate_personal + 0.75, 4000000::numeric, 60)
) as lp(loan_type, rate, max_amt, max_tenure)
where b.rate_home is not null
  and not exists (
    select 1 from public.loan_products existing
    where existing.bank_id = b.id and existing.loan_type = lp.loan_type
  );

commit;
