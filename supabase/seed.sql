-- 0. Create Auth Users (PIN: 123400 for all 3 accounts)
INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at, confirmation_token, email_change, email_change_token_new, recovery_token
) VALUES
  (
    '00000000-0000-0000-0000-000000000000',
    '11111111-1111-1111-1111-111111111111',
    'authenticated', 'authenticated',
    '03001112233@nexgen.local',
    crypt('123400', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"Tariq Mehmood"}',
    now(), now(), '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '22222222-2222-2222-2222-222222222222',
    'authenticated', 'authenticated',
    '03014445566@nexgen.local',
    crypt('123400', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"Ayesha Khan"}',
    now(), now(), '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '33333333-3333-3333-3333-333333333333',
    'authenticated', 'authenticated',
    '03217778899@nexgen.local',
    crypt('123400', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"Bilal Ahmed"}',
    now(), now(), '', '', '', ''
  )
ON CONFLICT (id) DO NOTHING;

INSERT INTO auth.identities (
  id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
) VALUES
  ('11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '{"sub":"11111111-1111-1111-1111-111111111111","email":"03001112233@nexgen.local"}', 'email', now(), now(), now()),
  ('22222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', '{"sub":"22222222-2222-2222-2222-222222222222","email":"03014445566@nexgen.local"}', 'email', now(), now(), now()),
  ('33333333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333', '{"sub":"33333333-3333-3333-3333-333333333333","email":"03217778899@nexgen.local"}', 'email', now(), now(), now())
ON CONFLICT DO NOTHING;

-- 1. Profiles
INSERT INTO public.profiles (id, role, full_name, phone) VALUES
  ('11111111-1111-1111-1111-111111111111', 'admin',  'Tariq Mehmood', '03001112233'),
  ('22222222-2222-2222-2222-222222222222', 'client', 'Ayesha Khan',   '03014445566'),
  ('33333333-3333-3333-3333-333333333333', 'client', 'Bilal Ahmed',   '03217778899')
ON CONFLICT (id) DO NOTHING;

-- 2. Internet Packages (PKR)
INSERT INTO public.packages (id, name, speed_label, monthly_price_pkr, description, is_archived) VALUES
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1', 'Basic Home',    '10 Mbps', 1800, 'Unlimited data for light browsing & WhatsApp', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', 'Standard Plus', '20 Mbps', 2500, 'Ideal for WFH, Zoom & HD streaming', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa3', 'Family Fiber',  '35 Mbps', 3500, 'Multi-device household & 4K streaming', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa4', 'Pro Ultra',     '50 Mbps', 5000, 'Low-latency gaming & office teams', false),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa5', 'Legacy 5M',     '5 Mbps',  1200, 'Discontinued starter plan', true)
ON CONFLICT (id) DO NOTHING;

-- 3. Customers
INSERT INTO public.customers (id, auth_user_id, package_id, full_name, phone, address_area, connection_status) VALUES
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', '22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', 'Ayesha Khan',    '03014445566', 'House 14, Block G, Johar Town',       'active'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', '33333333-3333-3333-3333-333333333333', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa3', 'Bilal Ahmed',    '03217778899', 'Flat 3, Main Boulevard, Gulberg III', 'active'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb3', NULL,                                   'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1', 'Usman Farooq',   '03339990011', 'Street 7, Satellite Town',            'suspended'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4', NULL,                                   'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', 'Sana Tariq',     '03452223344', 'House 88, Sector C, Bahria Town',     'active'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb5', NULL,                                   'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa4', 'Hamza Siddiqui', '03126667788', 'Shop 5, Model Town Link Road',        'active')
ON CONFLICT (id) DO NOTHING;

-- 4. Bills
INSERT INTO public.bills (id, customer_id, package_id, billing_month, due_date, package_name_snapshot, amount_pkr, status, last_reminded_at) VALUES
  ('cccccccc-cccc-cccc-cccc-ccccccccccc1', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', '2026-11-01', '2026-11-10', 'Standard Plus', 2500, 'paid',                 NULL),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc2', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa3', '2026-11-01', '2026-11-10', 'Family Fiber',  3500, 'unpaid',               '2026-11-07 10:15:00+05'),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc3', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa2', '2026-11-01', '2026-11-10', 'Standard Plus', 2500, 'pending_verification', NULL),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc4', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb3', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa1', '2026-10-01', '2026-10-10', 'Basic Home',    1800, 'overdue',              '2026-10-14 14:30:00+05'),
  ('cccccccc-cccc-cccc-cccc-ccccccccccc5', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb5', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaa4', '2026-11-01', '2026-11-10', 'Pro Ultra',     5000, 'paid',                 NULL)
ON CONFLICT (id) DO NOTHING;

-- 5. Payments
INSERT INTO public.payments (id, bill_id, customer_id, verified_by, receipt_number, method, submission_type, amount_pkr, transaction_ref, screenshot_path, verification_status, paid_at) VALUES
  ('dddddddd-dddd-dddd-dddd-ddddddddddd1', 'cccccccc-cccc-cccc-cccc-ccccccccccc1', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', NULL,                                   'RCP-202611-0001', 'easypaisa', 'simulated_checkout', 2500, NULL,          NULL, 'approved', '2026-11-05 14:20:00+05'),
  ('dddddddd-dddd-dddd-dddd-ddddddddddd2', 'cccccccc-cccc-cccc-cccc-ccccccccccc5', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb5', '11111111-1111-1111-1111-111111111111', 'RCP-202611-0002', 'cash',      'admin_manual',       5000, 'Cash Book #4', NULL, 'approved', '2026-11-06 18:05:00+05'),
  ('dddddddd-dddd-dddd-dddd-ddddddddddd3', 'cccccccc-cccc-cccc-cccc-ccccccccccc3', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4', NULL,                                   NULL,              'jazzcash',  'screenshot_proof',   2500, 'TID-9948120', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb4/cccccccc-cccc-cccc-cccc-ccccccccccc3.jpg', 'pending', NULL)
ON CONFLICT (id) DO NOTHING;

-- 6. Saved Payment Methods
INSERT INTO public.saved_payment_methods (id, customer_id, provider, account_title, masked_label, is_default) VALUES
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeee1', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', 'easypaisa', 'Ayesha Khan', 'EasyPaisa â€¢â€¢â€¢â€¢ 5566', true),
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeee2', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb1', 'jazzcash',  'Ayesha Khan', 'JazzCash â€¢â€¢â€¢â€¢ 5566',  false),
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeee3', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbb2', 'bank',      'Bilal Ahmed', 'Meezan Bank â€¢â€¢â€¢â€¢ 8899', true)
ON CONFLICT (id) DO NOTHING;