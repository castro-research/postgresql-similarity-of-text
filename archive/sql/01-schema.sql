-- https://www.postgresql.org/docs/current/pgtrgm.html
CREATE EXTENSION IF NOT EXISTS pg_trgm;
-- https://www.postgresql.org/docs/current/unaccent.html
CREATE EXTENSION IF NOT EXISTS unaccent;

-- ============================================================
-- users
--   custom_id        = custom_id_type || '-' || nnnn   e.g. ABCD-1234
--   custom_id_type    = prefix                          e.g. ABCD
--   short_custom_id   = last letter of prefix || '-' || nnnn  e.g. D-1234
-- ============================================================
CREATE TABLE users (
    id                  BIGSERIAL PRIMARY KEY,
    custom_id           TEXT NOT NULL,
    custom_id_type      TEXT NOT NULL,
    short_custom_id     TEXT NOT NULL,
    full_name           TEXT NOT NULL,

    custom_id_tsv       tsvector GENERATED ALWAYS AS (to_tsvector('simple', custom_id)) STORED,
    custom_id_type_tsv  tsvector GENERATED ALWAYS AS (to_tsvector('simple', custom_id_type)) STORED,
    short_custom_id_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', short_custom_id)) STORED,
    full_name_tsv       tsvector GENERATED ALWAYS AS (to_tsvector('simple', full_name)) STORED
);

CREATE INDEX idx_users_custom_id_tsv        ON users USING GIN (custom_id_tsv);
CREATE INDEX idx_users_custom_id_type_tsv   ON users USING GIN (custom_id_type_tsv);
CREATE INDEX idx_users_short_custom_id_tsv  ON users USING GIN (short_custom_id_tsv);
CREATE INDEX idx_users_full_name_tsv        ON users USING GIN (full_name_tsv);

-- trigram, only on full_name, for fuzzy/similarity search (%, similarity())
CREATE INDEX idx_users_full_name_trgm       ON users USING GIN (full_name gin_trgm_ops);

-- ============================================================
-- customer
-- ============================================================
CREATE TABLE customer (
    id            BIGSERIAL PRIMARY KEY,
    full_name     TEXT NOT NULL,

    full_name_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', full_name)) STORED
);

CREATE INDEX idx_customer_full_name_tsv  ON customer USING GIN (full_name_tsv);
CREATE INDEX idx_customer_full_name_trgm ON customer USING GIN (full_name gin_trgm_ops);
