-- Fuzzy search smoke test: run this BEFORE 03-report.sql, right after seeding,
-- to sanity-check that trigram similarity actually finds typo'd / accent-less
-- input against the seeded data. Not part of docker-entrypoint-initdb.d auto-run.
--
-- run with:
--   docker exec -i pgtrgm-demo psql -U demo -d demo -f /sql-manual/00-fuzzy-search-test.sql
--
-- Note on why plain `%` similarity can fail here: pg_trgm's default
-- similarity_threshold (0.3) is computed over the WHOLE string. A short typo'd
-- word (e.g. "juão" vs "Joao Silva") drowns in a longer full_name, so its
-- whole-string score falls under the threshold even though the word itself is
-- an obvious match. word_similarity() (best-matching substring) and ordering
-- by the `<->` distance operator (always returns the closest rows, threshold
-- or not) are the two techniques that make this usable in practice.

\echo '=== seeding 3 known rows to search for ==='
INSERT INTO users (custom_id_type, custom_id, short_custom_id, full_name) VALUES
    ('TEST', 'TEST-0001', 'T-0001', 'Joao Silva'),
    ('TEST', 'TEST-0002', 'T-0002', 'Damasco Souza'),
    ('TEST', 'TEST-0003', 'T-0003', 'Alex Pereira');

\echo '=== "juão" -> should surface "Joao Silva" (word_similarity + unaccent) ==='
SELECT full_name, word_similarity(unaccent('juão'), unaccent(full_name)) AS score
FROM users
ORDER BY unaccent(full_name) <-> unaccent('juão')
LIMIT 5;

\echo '=== "damasgo" -> should surface "Damasco Souza" ==='
SELECT full_name, word_similarity(unaccent('damasgo'), unaccent(full_name)) AS score
FROM users
ORDER BY unaccent(full_name) <-> unaccent('damasgo')
LIMIT 5;

\echo '=== "Arlex" -> should surface "Alex Pereira" ==='
SELECT full_name, word_similarity(unaccent('Arlex'), unaccent(full_name)) AS score
FROM users
ORDER BY unaccent(full_name) <-> unaccent('Arlex')
LIMIT 5;

\echo '=== cleaning up test rows ==='
DELETE FROM users WHERE custom_id_type = 'TEST';
