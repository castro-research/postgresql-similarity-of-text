-- Parametrized seed script: run manually (NOT part of docker-entrypoint-initdb.d auto-run)
-- so each demo size can be seeded on demand into a freshly-reset schema.
--
-- usage:
--   docker exec -i pgtrgm-demo psql -U demo -d demo -v rows=10000 -f /sql-manual/02-seed.sql
--
-- defaults to 1,000,000 rows if :rows is not provided.
\if :{?rows}
\else
    \set rows 1000000
\endif

\echo === seeding :rows rows into users and customer ===

TRUNCATE TABLE users RESTART IDENTITY;
TRUNCATE TABLE customer RESTART IDENTITY;

-- helper generators, dropped at the end of this script
CREATE OR REPLACE FUNCTION random_first_name() RETURNS text AS $$
    SELECT (ARRAY[
        'Ana','Beatriz','Carlos','Daniel','Eduarda','Fernando','Gabriela','Henrique',
        'Isabela','Joao','Karina','Lucas','Mariana','Nicolas','Otavio','Patricia',
        'Rafael','Sofia','Thiago','Vanessa','William','Yasmin','Bruno','Camila',
        'Diego','Elisa','Felipe','Gustavo','Helena','Igor','Julia','Kevin','Laura',
        'Marcelo','Natalia','Pedro','Rodrigo','Sabrina','Tatiane','Vitor'
    ])[1 + floor(random() * 40)::int];
$$ LANGUAGE sql VOLATILE;

CREATE OR REPLACE FUNCTION random_last_name() RETURNS text AS $$
    SELECT (ARRAY[
        'Silva','Souza','Oliveira','Santos','Pereira','Costa','Rodrigues','Almeida',
        'Nascimento','Lima','Araujo','Fernandes','Carvalho','Gomes','Martins','Rocha',
        'Ribeiro','Alves','Monteiro','Mendes','Barros','Freitas','Barbosa','Pinto',
        'Moura','Cavalcanti','Dias','Castro','Campos','Cardoso','Teixeira','Correia',
        'Vieira','Machado','Lopes','Marques','Nunes','Moreira','Batista','Ramos'
    ])[1 + floor(random() * 40)::int];
$$ LANGUAGE sql VOLATILE;

CREATE OR REPLACE FUNCTION random_prefix() RETURNS text AS $$
    SELECT chr(65 + floor(random() * 26)::int) ||
           chr(65 + floor(random() * 26)::int) ||
           chr(65 + floor(random() * 26)::int) ||
           chr(65 + floor(random() * 26)::int);
$$ LANGUAGE sql VOLATILE;

-- ============================================================
-- :rows users
-- ============================================================
INSERT INTO users (custom_id_type, custom_id, short_custom_id, full_name)
SELECT
    g.code,
    g.code || '-' || g.num,
    right(g.code, 1) || '-' || g.num,
    random_first_name() || ' ' || random_first_name() || ' ' || random_last_name() || ' ' || random_last_name()
FROM (
    SELECT
        random_prefix() AS code,
        lpad(floor(random() * 10000)::int::text, 4, '0') AS num
    FROM generate_series(1, :rows)
) g;

-- ============================================================
-- :rows customers
-- ============================================================
INSERT INTO customer (full_name)
SELECT random_first_name() || ' ' || random_first_name() || ' ' || random_last_name() || ' ' || random_last_name()
FROM generate_series(1, :rows);

DROP FUNCTION random_first_name();
DROP FUNCTION random_last_name();
DROP FUNCTION random_prefix();

VACUUM (ANALYZE) users;
VACUUM (ANALYZE) customer;
