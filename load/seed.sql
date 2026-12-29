-- TEST ONLY: 50 fictional synthetic accounts, isolated Compose project
INSERT INTO studio_users(login, starting_credits)
SELECT 'load' || n, 5 FROM generate_series(1, 50) AS n
ON CONFLICT (login) DO NOTHING;
