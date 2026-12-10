/* Execute depois de registrar os resultados da fase COM indices.
   Remove somente os tres indices compostos adicionais da otimizacao.
   Os indices de PK, UNIQUE e suporte de FK permanecem. */
USE db_financetec_23211;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.tbl_clientes') AND name=N'IX_tbl_clientes_nome_agencia')
    DROP INDEX IX_tbl_clientes_nome_agencia ON dbo.tbl_clientes;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.tbl_transacoes') AND name=N'IX_tbl_transacoes_data_cliente')
    DROP INDEX IX_tbl_transacoes_data_cliente ON dbo.tbl_transacoes;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.tbl_transacoes') AND name=N'IX_tbl_transacoes_cliente_valor')
    DROP INDEX IX_tbl_transacoes_cliente_valor ON dbo.tbl_transacoes;
GO
