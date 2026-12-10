/* =====================================================================
   FINANCETEC - INDICES ADICIONAIS PARA OTIMIZACAO NO SQL SERVER
   Execute somente DEPOIS de registrar a fase sem indices extras.
   Execute uma vez. Depois rode novamente 02_benchmark_sem_indices.sql.
   ===================================================================== */
USE db_financetec_23211;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.tbl_clientes') AND name=N'IX_tbl_clientes_nome_agencia')
    CREATE NONCLUSTERED INDEX IX_tbl_clientes_nome_agencia
        ON dbo.tbl_clientes (nome, id_agencia);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.tbl_transacoes') AND name=N'IX_tbl_transacoes_data_cliente')
    CREATE NONCLUSTERED INDEX IX_tbl_transacoes_data_cliente
        ON dbo.tbl_transacoes (data_hora, id_cliente);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.tbl_transacoes') AND name=N'IX_tbl_transacoes_cliente_valor')
    CREATE NONCLUSTERED INDEX IX_tbl_transacoes_cliente_valor
        ON dbo.tbl_transacoes (id_cliente, valor);
GO

UPDATE STATISTICS dbo.tbl_clientes;
UPDATE STATISTICS dbo.tbl_transacoes;
GO

SELECT name, type_desc FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.tbl_clientes');
SELECT name, type_desc FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.tbl_transacoes');
GO
