/* =====================================================================
   FINANCETEC - BENCHMARK SQL SERVER / CENARIO BASE (SEM INDICES EXTRAS)
   RM 23211 | Execute em db_financetec_23211.

   Antes de executar, no SSMS habilite Include Actual Execution Plan
   (Ctrl+M). STATISTICS TIME/IO registra tempos e leituras do servidor.
   Execute em cada tamanho de base (100/500 e 325000/325000).
   ===================================================================== */
USE db_financetec_23211;
GO
SET NOCOUNT ON;
SET STATISTICS TIME ON;
SET STATISTICS IO ON;
GO

SELECT 'CONTAGEM DA BASE' AS etapa;
SELECT COUNT(*) AS total_clientes FROM dbo.tbl_clientes;
SELECT COUNT(*) AS total_transacoes FROM dbo.tbl_transacoes;
GO

/* TESTE A1 - Varredura total de clientes. */
SELECT * FROM dbo.tbl_clientes;
GO

/* TESTE A2 - Varredura total de transacoes. */
SELECT * FROM dbo.tbl_transacoes;
GO

/* TESTE B1 - Filtro por intervalo de data. */
SELECT *
FROM dbo.tbl_transacoes
WHERE data_hora BETWEEN '2022-01-01T00:00:00' AND '2023-12-31T23:59:59';
GO

/* TESTE B2 - Busca parcial com curinga inicial. */
SELECT *
FROM dbo.tbl_clientes
WHERE nome LIKE N'%Silva%';
GO

/* TESTE C - INNER JOIN, GROUP BY e ORDER BY SUM(valor) DESC. */
SELECT
    c.id,
    c.nome,
    SUM(t.valor) AS volume_total
FROM dbo.tbl_clientes AS c
INNER JOIN dbo.tbl_transacoes AS t
    ON t.id_cliente = c.id
GROUP BY c.id, c.nome
ORDER BY volume_total DESC;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* No SSMS, salve o plano real de cada teste pela aba Execution Plan:
   clique com o botao direito no plano > Save Execution Plan As... (.sqlplan).
*/
