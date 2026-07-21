\echo '=== row counts ==='
SELECT 'users' AS table_name, count(*) FROM users
UNION ALL
SELECT 'customer', count(*) FROM customer;

\echo '=== database size ==='
SELECT pg_size_pretty(pg_database_size(current_database())) AS database_size;

\echo '=== per-table breakdown (total / data-only / indexes-only) ==='
SELECT
    c.relname                                      AS table_name,
    pg_size_pretty(pg_total_relation_size(c.oid))  AS total_size,
    pg_size_pretty(pg_relation_size(c.oid))        AS table_data_size,
    pg_size_pretty(pg_indexes_size(c.oid))         AS indexes_size
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relkind = 'r'
  AND n.nspname = 'public'
  AND c.relname IN ('users', 'customer')
ORDER BY c.relname;

\echo '=== per-index breakdown ==='
SELECT
    t.relname                                AS table_name,
    i.relname                                AS index_name,
    pg_size_pretty(pg_relation_size(i.oid))  AS index_size
FROM pg_index ix
JOIN pg_class i ON i.oid = ix.indexrelid
JOIN pg_class t ON t.oid = ix.indrelid
JOIN pg_namespace n ON n.oid = t.relnamespace
WHERE n.nspname = 'public'
  AND t.relname IN ('users', 'customer')
ORDER BY t.relname, i.relname;
