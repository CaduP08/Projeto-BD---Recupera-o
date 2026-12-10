-- FINANCETEC RM 23211 - verificação rápida de dependências da Parte 3
USE db_financetec_23211;

SELECT 'tbl_agencias' AS objeto, COUNT(*) AS registros FROM tbl_agencias
UNION ALL SELECT 'tbl_clientes', COUNT(*) FROM tbl_clientes
UNION ALL SELECT 'tbl_tipos_operacao', COUNT(*) FROM tbl_tipos_operacao
UNION ALL SELECT 'tbl_transacoes', COUNT(*) FROM tbl_transacoes
UNION ALL SELECT 'tbl_log_fraudes', COUNT(*) FROM tbl_log_fraudes;

SHOW FULL TABLES WHERE Table_type = 'VIEW';
SHOW FUNCTION STATUS WHERE Db = 'db_financetec_23211' AND Name = 'fn_calcular_custo_operacao';
SHOW TRIGGERS FROM db_financetec_23211;
SHOW INDEX FROM tbl_clientes;
SHOW INDEX FROM tbl_transacoes;
