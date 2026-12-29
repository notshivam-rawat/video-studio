\set ON_ERROR_STOP on
\getenv worker_pass WORKER_DB_PASSWORD
BEGIN;

CREATE ROLE studio_worker LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE
    PASSWORD :'worker_pass';

CREATE TABLE studio_users (
    login text PRIMARY KEY,
    starting_credits integer NOT NULL CHECK (starting_credits >= 0),
    last_request timestamptz
);

-- Fictional accounts for this local demo
INSERT INTO studio_users(login, starting_credits)
VALUES ('alice', 5), ('bob', 5);

CREATE TABLE video_jobs (
    id uuid PRIMARY KEY,
    owner_name text NOT NULL REFERENCES studio_users(login),
    request_key uuid NOT NULL,
    state text NOT NULL DEFAULT 'QUEUED'
        CHECK (state IN ('QUEUED', 'RUNNING', 'SUCCEEDED', 'FAILED')),
    attempts integer NOT NULL DEFAULT 0 CHECK (attempts BETWEEN 0 AND 3),
    created_at timestamptz NOT NULL DEFAULT now(),
    next_check timestamptz NOT NULL DEFAULT now(),
    UNIQUE(owner_name, request_key)
);

CREATE INDEX video_jobs_due ON video_jobs(state, next_check);

GRANT SELECT, UPDATE(last_request) ON studio_users TO studio_app;
GRANT SELECT, INSERT(id, owner_name, request_key) ON video_jobs TO studio_app;
GRANT SELECT(id, state, attempts, created_at, next_check),
      UPDATE(state, attempts, next_check) ON video_jobs TO studio_worker;

ALTER TABLE studio_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE video_jobs ENABLE ROW LEVEL SECURITY;

CREATE POLICY my_balance ON studio_users TO studio_app
    USING (login = current_setting('studio.login', true));
CREATE POLICY my_jobs ON video_jobs TO studio_app
    USING (owner_name = current_setting('studio.login', true))
    WITH CHECK (owner_name = current_setting('studio.login', true));
CREATE POLICY worker_processing ON video_jobs TO studio_worker
    USING (true) WITH CHECK (true);

COMMIT;
