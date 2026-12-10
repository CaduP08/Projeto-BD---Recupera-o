/* FINANCETEC - VALIDACAO DO AMBIENTE MYSQL | RM 23211 */
USE db_financetec_23211;

SELECT VERSION() AS versao_mysql,
       @@version_comment AS distribuicao,
       @@innodb_buffer_pool_size AS innodb_buffer_pool_bytes;

SELECT 'tbl_agencias' AS tabela, COUNT(*) AS total FROM tbl_agencias
UNION ALL SELECT 'tbl_clientes', COUNT(*) FROM tbl_clientes
UNION ALL SELECT 'tbl_tipos_operacao', COUNT(*) FROM tbl_tipos_operacao
UNION ALL SELECT 'tbl_transacoes', COUNT(*) FROM tbl_transacoes
UNION ALL SELECT 'tbl_log_fraudes', COUNT(*) FROM tbl_log_fraudes;

SHOW INDEX FROM tbl_clientes;
SHOW INDEX FROM tbl_transacoes;
