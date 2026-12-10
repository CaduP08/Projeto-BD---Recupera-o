/* Execute depois de registrar os resultados da fase COM indices.
   Remove somente os tres indices adicionais criados em 06_criar_indices_otimizacao.sql.
   Os indices de PK, UNIQUE e suporte de FK permanecem. */
USE db_financetec_23211;
DROP INDEX idx_clientes_nome_agencia ON tbl_clientes;
DROP INDEX idx_transacoes_data_cliente ON tbl_transacoes;
DROP INDEX idx_transacoes_cliente_valor ON tbl_transacoes;
