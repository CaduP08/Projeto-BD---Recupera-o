-- =====================================================================
-- FINANCETEC - CONSULTAS DQL (Q1 A Q6)
-- RM: 23211 | Banco: db_financetec_23211
-- Execute depois de 01_ddl_rotinas.sql e 03_dados_exemplo.sql.
-- =====================================================================

USE db_financetec_23211;

-- ---------------------------------------------------------------------
-- Q1 - Extrato legivel usando CONCAT, UPPER, DATE_FORMAT e ROUND.
-- ---------------------------------------------------------------------
SELECT
    CONCAT('Operacao #', t.id, ' - ', UPPER(tp.descricao)) AS extrato,
    c.nome AS cliente,
    a.cidade AS cidade_agencia,
    DATE_FORMAT(t.data_hora, '%d/%m/%Y %H:%i') AS data_operacao,
    ROUND(t.valor, 2) AS valor_operacao,
    ROUND(t.taxa_aplicada, 2) AS valor_final_com_taxa
FROM tbl_transacoes AS t
INNER JOIN tbl_clientes AS c ON c.id = t.id_cliente
INNER JOIN tbl_tipos_operacao AS tp ON tp.id = t.id_tipo
INNER JOIN tbl_agencias AS a ON a.id = c.id_agencia
ORDER BY t.data_hora DESC, t.id DESC;

-- ---------------------------------------------------------------------
-- Q2 - INNER JOIN nas quatro tabelas, com BETWEEN e IN.
-- ---------------------------------------------------------------------
SELECT
    t.id AS id_transacao,
    c.nome AS cliente,
    a.codigo_agencia,
    a.cidade,
    tp.descricao AS tipo_operacao,
    t.valor,
    t.data_hora,
    t.status_auditoria
FROM tbl_transacoes AS t
INNER JOIN tbl_clientes AS c ON c.id = t.id_cliente
INNER JOIN tbl_agencias AS a ON a.id = c.id_agencia
INNER JOIN tbl_tipos_operacao AS tp ON tp.id = t.id_tipo
WHERE t.valor BETWEEN 500.00 AND 15000.00
  AND tp.descricao IN ('PIX', 'TED', 'Empréstimo')
  AND t.data_hora BETWEEN '2021-01-01 00:00:00' AND '2026-12-31 23:59:59'
ORDER BY t.data_hora DESC;

-- ---------------------------------------------------------------------
-- Q3 - Clientes/agencias sem transacoes, usando LEFT JOIN e IS NULL.
-- Uma agencia sem clientes tambem aparece, com os dados do cliente nulos.
-- ---------------------------------------------------------------------
SELECT
    a.id AS id_agencia,
    a.codigo_agencia,
    a.cidade,
    c.id AS id_cliente,
    c.nome AS cliente_sem_transacao
FROM tbl_agencias AS a
LEFT JOIN tbl_clientes AS c ON c.id_agencia = a.id
LEFT JOIN tbl_transacoes AS t ON t.id_cliente = c.id
WHERE t.id IS NULL
ORDER BY a.cidade, c.nome;

-- ---------------------------------------------------------------------
-- Q4 - Agregacao por cidade e descricao: COUNT, SUM, AVG, MAX,
-- GROUP BY e HAVING com media acima de R$ 2.000,00.
-- ---------------------------------------------------------------------
SELECT
    a.cidade,
    tp.descricao AS tipo_operacao,
    COUNT(t.id) AS quantidade_operacoes,
    SUM(t.valor) AS soma_valores,
    AVG(t.valor) AS media_valores,
    MAX(t.valor) AS maior_operacao
FROM tbl_transacoes AS t
INNER JOIN tbl_clientes AS c ON c.id = t.id_cliente
INNER JOIN tbl_agencias AS a ON a.id = c.id_agencia
INNER JOIN tbl_tipos_operacao AS tp ON tp.id = t.id_tipo
GROUP BY a.cidade, tp.descricao
HAVING AVG(t.valor) > 2000.00
ORDER BY a.cidade, media_valores DESC;

-- ---------------------------------------------------------------------
-- Q5 - CTE: clientes cujo volume transacionado supera a media
-- do volume por cliente dentro da propria agencia.
-- ---------------------------------------------------------------------
WITH volume_por_cliente AS (
    SELECT
        c.id AS id_cliente,
        c.nome,
        c.id_agencia,
        SUM(t.valor) AS volume_total
    FROM tbl_clientes AS c
    INNER JOIN tbl_transacoes AS t ON t.id_cliente = c.id
    GROUP BY c.id, c.nome, c.id_agencia
),
media_por_agencia AS (
    SELECT
        id_agencia,
        AVG(volume_total) AS media_volume_agencia
    FROM volume_por_cliente
    GROUP BY id_agencia
)
SELECT
    a.cidade,
    vpc.id_cliente,
    vpc.nome AS cliente,
    vpc.volume_total,
    mpa.media_volume_agencia
FROM volume_por_cliente AS vpc
INNER JOIN media_por_agencia AS mpa ON mpa.id_agencia = vpc.id_agencia
INNER JOIN tbl_agencias AS a ON a.id = vpc.id_agencia
WHERE vpc.volume_total > mpa.media_volume_agencia
ORDER BY a.cidade, vpc.volume_total DESC;

-- ---------------------------------------------------------------------
-- Q6 - Consulta diretamente sobre a View, aplicando a Stored Function.
-- A funcao soma a taxa_base do tipo com os 4% individuais do RM 23211.
-- ---------------------------------------------------------------------
SELECT
    v.id AS id_transacao,
    c.nome AS cliente,
    tp.descricao AS tipo_operacao,
    v.valor,
    tp.taxa_base,
    fn_calcular_custo_operacao(v.valor, tp.taxa_base) AS valor_final_calculado,
    v.data_hora
FROM vw_operacoes_validas AS v
INNER JOIN tbl_clientes AS c ON c.id = v.id_cliente
INNER JOIN tbl_tipos_operacao AS tp ON tp.id = v.id_tipo
ORDER BY v.data_hora DESC;
