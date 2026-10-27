\set ON_ERROR_STOP on
CREATE TABLE users (inventory_id integer PRIMARY KEY, settings jsonb, updated_at timestamptz);
INSERT INTO users VALUES (1, '{}', now());
PREPARE update_security(text,text) AS UPDATE users SET settings=jsonb_set(COALESCE(settings,'{}'::jsonb), ARRAY['twoFactor']::text[], CAST($1 AS jsonb), true), updated_at=now() WHERE inventory_id=1 AND (CAST($2 AS text) IS NULL OR COALESCE(settings -> 'twoFactor','null'::jsonb)=CAST($2 AS jsonb) OR COALESCE(settings -> 'twoFactor','null'::jsonb)=CAST($1 AS jsonb)) RETURNING settings::text;
EXECUTE update_security('{"id":"a"}', 'null');
EXECUTE update_security('{"id":"a"}', 'null');
EXECUTE update_security('{"id":"b","disabled":true}', '{"id":"a"}');
EXECUTE update_security('{"id":"a"}', 'null');
DO $$ BEGIN IF (SELECT settings -> 'twoFactor' ->> 'id' FROM users WHERE inventory_id=1) <> 'b' THEN RAISE EXCEPTION 'stale write overwrote new setting'; END IF; END $$;
