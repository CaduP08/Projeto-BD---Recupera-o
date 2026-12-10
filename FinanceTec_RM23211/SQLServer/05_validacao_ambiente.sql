/* FINANCETEC - VALIDACAO DO AMBIENTE SQL SERVER | RM 23211 */
USE db_financetec_23211;
GO
SELECT @@VERSION AS versao_completa,
       SERVERPROPERTY('Edition') AS edicao,
       SERVERPROPERTY('ProductVersion') AS versao_produto,
       SERVERPROPERTY('ProductLevel') AS nivel_produto;
GO
SELECT 'tbl_agencias' AS tabela, COUNT_BIG(*) AS total FROM dbo.tbl_agencias
UNION ALL SELECT 'tbl_clientes', COUNT_BIG(*) FROM dbo.tbl_clientes
UNION ALL SELECT 'tbl_tipos_operacao', COUNT_BIG(*) FROM dbo.tbl_tipos_operacao
UNION ALL SELECT 'tbl_transacoes', COUNT_BIG(*) FROM dbo.tbl_transacoes
UNION ALL SELECT 'tbl_log_fraudes', COUNT_BIG(*) FROM dbo.tbl_log_fraudes;
GO
EXEC sys.sp_helpindex N'dbo.tbl_clientes';
EXEC sys.sp_helpindex N'dbo.tbl_transacoes';
GO
