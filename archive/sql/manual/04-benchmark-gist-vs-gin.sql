-- manual benchmark: NOT part of docker-entrypoint-initdb.d auto-run.
-- run with:
--   docker exec -i pgtrgm-demo psql -U demo -d demo -f /sql-manual/04-benchmark-gist-vs-gin.sql
--
-- builds a GiST mirror of users/customer (same rows, same tsvector/trigram
-- columns, but indexed with GiST instead of GIN) so GIN and GiST can be
-- compared side by side on: index build time, index size, query time and
-- write ("transaction") time.

\timing on
SET track_io_timing = on;

-- ============================================================
-- 1) GiST mirror tables
-- ============================================================
\echo '--- creating users_gist / customer_gist (structure only, no indexes yet) ---'
DROP TABLE IF EXISTS users_gist;
CREATE TABLE users_gist (LIKE users INCLUDING GENERATED);

DROP TABLE IF EXISTS customer_gist;
CREATE TABLE customer_gist (LIKE customer INCLUDING GENERATED);

\echo '--- copying rows into users_gist ---'
INSERT INTO users_gist (id, custom_id, custom_id_type, short_custom_id, full_name)
SELECT id, custom_id, custom_id_type, short_custom_id, full_name FROM users;

\echo '--- copying rows into customer_gist ---'
INSERT INTO customer_gist (id, full_name)
SELECT id, full_name FROM customer;

ALTER TABLE users_gist ADD PRIMARY KEY (id);
ALTER TABLE customer_gist ADD PRIMARY KEY (id);

\echo '=== GiST index build times (compare each with the matching GIN one from 01-schema.sql) ==='
CREATE INDEX idx_users_gist_custom_id_tsv       ON users_gist USING GIST (custom_id_tsv);
CREATE INDEX idx_users_gist_custom_id_type_tsv  ON users_gist USING GIST (custom_id_type_tsv);
CREATE INDEX idx_users_gist_short_custom_id_tsv ON users_gist USING GIST (short_custom_id_tsv);
CREATE INDEX idx_users_gist_full_name_tsv       ON users_gist USING GIST (full_name_tsv);
CREATE INDEX idx_users_gist_full_name_trgm      ON users_gist USING GIST (full_name gist_trgm_ops);

CREATE INDEX idx_customer_gist_full_name_tsv    ON customer_gist USING GIST (full_name_tsv);
CREATE INDEX idx_customer_gist_full_name_trgm   ON customer_gist USING GIST (full_name gist_trgm_ops);

VACUUM (ANALYZE) users_gist;
VACUUM (ANALYZE) customer_gist;

\echo '=== index sizes: GIN vs GiST, side by side ==='
SELECT
    t.relname AS table_name,
    i.relname AS index_name,
    am.amname AS index_type,
    pg_size_pretty(pg_relation_size(i.oid)) AS index_size
FROM pg_index ix
JOIN pg_class i     ON i.oid = ix.indexrelid
JOIN pg_class t     ON t.oid = ix.indrelid
JOIN pg_am am       ON am.oid = i.relam
JOIN pg_namespace n ON n.oid = t.relnamespace
WHERE n.nspname = 'public'
  AND t.relname IN ('users', 'users_gist', 'customer', 'customer_gist')
ORDER BY t.relname, i.relname;

-- ============================================================
-- 2) query cost: identical query, GIN table vs GiST table
--    (BUFFERS + track_io_timing splits real disk-I/O time from
--     the rest, which is a reasonable proxy for CPU time here)
-- ============================================================
\echo '=== trigram similarity search: GIN (users) ==='
EXPLAIN (ANALYZE, BUFFERS, TIMING)
SELECT count(*) FROM users WHERE full_name % 'Carlos Eduardo Silva Santos';

\echo '=== trigram similarity search: GiST (users_gist) ==='
EXPLAIN (ANALYZE, BUFFERS, TIMING)
SELECT count(*) FROM users_gist WHERE full_name % 'Carlos Eduardo Silva Santos';

\echo '=== substring / ILIKE, trigram-assisted: GIN ==='
EXPLAIN (ANALYZE, BUFFERS, TIMING)
SELECT count(*) FROM users WHERE full_name ILIKE '%duard%';

\echo '=== substring / ILIKE, trigram-assisted: GiST ==='
EXPLAIN (ANALYZE, BUFFERS, TIMING)
SELECT count(*) FROM users_gist WHERE full_name ILIKE '%duard%';

\echo '=== full-text tsvector match: GIN ==='
EXPLAIN (ANALYZE, BUFFERS, TIMING)
SELECT count(*) FROM users WHERE full_name_tsv @@ to_tsquery('simple', 'Carlos & Silva');

\echo '=== full-text tsvector match: GiST ==='
EXPLAIN (ANALYZE, BUFFERS, TIMING)
SELECT count(*) FROM users_gist WHERE full_name_tsv @@ to_tsquery('simple', 'Carlos & Silva');

-- ============================================================
-- 3) write / "transaction" cost: bulk UPDATE that forces every
--    tsvector + trigram index to be maintained, rolled back so
--    it can be re-run repeatedly without drifting the dataset
-- ============================================================
\echo '=== write cost: UPDATE ~100k rows, GIN indexes (users) ==='
BEGIN;
UPDATE users SET full_name = full_name || ' ' WHERE id % 10 = 0;
ROLLBACK;

\echo '=== write cost: UPDATE ~100k rows, GiST indexes (users_gist) ==='
BEGIN;
UPDATE users_gist SET full_name = full_name || ' ' WHERE id % 10 = 0;
ROLLBACK;

\timing off
