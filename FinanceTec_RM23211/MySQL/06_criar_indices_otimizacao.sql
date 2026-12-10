/* =====================================================================
   FINANCETEC - INDICES ADICIONAIS PARA OTIMIZACAO NO MYSQL
   Execute somente DEPOIS de terminar e registrar a fase sem indices extras.
   Execute uma vez. Depois rode novamente 05_benchmark_sem_indices.sql.
   ===================================================================== */
USE db_financetec_23211;

CREATE INDEX idx_clientes_nome_agencia
    ON tbl_clientes (nome, id_agencia);

CREATE INDEX idx_transacoes_data_cliente
    ON tbl_transacoes (data_hora, id_cliente);

CREATE INDEX idx_transacoes_cliente_valor
    ON tbl_transacoes (id_cliente, valor);

ANALYZE TABLE tbl_clientes;
ANALYZE TABLE tbl_transacoes;

SHOW INDEX FROM tbl_clientes;
SHOW INDEX FROM tbl_transacoes;
