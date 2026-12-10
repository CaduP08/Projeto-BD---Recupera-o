/* =====================================================================
   FINANCETEC - BENCHMARK MYSQL / CENARIO BASE (SEM INDICES EXTRAS)
   RM 23211 | Execute depois da Parte 1 e da procedure de carga.

   Requisito: MySQL 8.0.18+ para EXPLAIN ANALYZE.
   Execute este arquivo em cada tamanho de base (100/500 e 325000/325000).
   Registre separadamente o resultado de EXPLAIN ANALYZE e o tempo da
   execucao SELECT que retorna as linhas ao cliente.
   ===================================================================== */

USE db_financetec_23211;

SELECT 'CONTAGEM DA BASE' AS etapa;
SELECT COUNT(*) AS total_clientes FROM tbl_clientes;
SELECT COUNT(*) AS total_transacoes FROM tbl_transacoes;

/* TESTE A1 - Varredura total de clientes. */
EXPLAIN ANALYZE
SELECT * FROM tbl_clientes;
SELECT * FROM tbl_clientes;

/* TESTE A2 - Varredura total de transacoes. */
EXPLAIN ANALYZE
SELECT * FROM tbl_transacoes;
SELECT * FROM tbl_transacoes;

/* TESTE B1 - Filtro por intervalo de data (mesmo intervalo nos dois SGBDs). */
EXPLAIN ANALYZE
SELECT *
FROM tbl_transacoes
WHERE data_hora BETWEEN '2022-01-01 00:00:00' AND '2023-12-31 23:59:59';

SELECT *
FROM tbl_transacoes
WHERE data_hora BETWEEN '2022-01-01 00:00:00' AND '2023-12-31 23:59:59';

/* TESTE B2 - Busca parcial com curinga inicial. */
EXPLAIN ANALYZE
SELECT *
FROM tbl_clientes
WHERE nome LIKE '%Silva%';

SELECT *
FROM tbl_clientes
WHERE nome LIKE '%Silva%';

/* TESTE C - INNER JOIN, GROUP BY e ORDER BY SUM(valor) DESC. */
EXPLAIN ANALYZE
SELECT
    c.id,
    c.nome,
    SUM(t.valor) AS volume_total
FROM tbl_clientes AS c
INNER JOIN tbl_transacoes AS t
    ON t.id_cliente = c.id
GROUP BY c.id, c.nome
ORDER BY volume_total DESC;

SELECT
    c.id,
    c.nome,
    SUM(t.valor) AS volume_total
FROM tbl_clientes AS c
INNER JOIN tbl_transacoes AS t
    ON t.id_cliente = c.id
GROUP BY c.id, c.nome
ORDER BY volume_total DESC;

/* Apoio: revisar estatisticas e indices presentes na fase-base. */
SHOW INDEX FROM tbl_clientes;
SHOW INDEX FROM tbl_transacoes;
