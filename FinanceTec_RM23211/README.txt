FINANCETEC: PESQUISA ORIENTADA E BENCHMARK DE ESCALA
RM: 23211
================================================================

PERSONALIZACAO DO PROJETO
-------------------------
D1 = 2 (par) -> bloquear transacoes acima de R$ 15.000,00
D2 = 1 -> taxa administrativa individual de 4%
D3 = 1 -> 300.000 + (1 x 25.000) = 325.000 registros
Banco: db_financetec_23211

INTERPRETACAO DA BASE MASSIVA
-----------------------------
O enunciado define o volume de D3 para a tabela de clientes/transacoes e pede
varredura total nas duas tabelas. Para permitir comparar os testes A1 e A2 com
volume equivalente, este pacote usa 325.000 linhas em tbl_clientes E 325.000
linhas em tbl_transacoes no cenario massivo. Essa interpretacao esta declarada
no relatorio; se o professor tiver definido que 325.000 e o total combinado,
ajuste os parametros da procedure antes de coletar os resultados.

CONTEUDO DO PACOTE
------------------
Pasta MySQL:
  01_ddl_rotinas.sql                 Estrutura e objetos da Parte 1 no MySQL.
  02_consultas_dql.sql               Consultas Q1 a Q6 da Parte 1.
  03_dados_exemplo.sql               Dados de referencia ficticios.
  04_benchmark_carga.sql             Stored Procedure WHILE para gerar dados.
  05_benchmark_sem_indices.sql       Testes A1, A2, B1, B2 e C + EXPLAIN ANALYZE.
  06_criar_indices_otimizacao.sql    Indices compostos adicionais.
  07_remover_indices_otimizacao.sql  Remove os tres indices extras.
  08_validacao_ambiente.sql          Versao, contagens e indices presentes.

Pasta SQLServer:
  01_estrutura_e_carga.sql           Replica as tabelas e cria a procedure WHILE.
  02_benchmark_sem_indices.sql       Testes A1, A2, B1, B2 e C + STATISTICS TIME/IO.
  03_criar_indices_otimizacao.sql    Indices compostos adicionais.
  04_remover_indices_otimizacao.sql  Remove os tres indices extras.
  05_validacao_ambiente.sql          Versao, edicao, contagens e indices.

Arquivos complementares:
  Relatorio_Parte2_RM23211.docx       Pesquisa tecnica e espacos para analise.
  Matriz_Resultados_Benchmark.csv     40 combinacoes para tempos reais.
  Capturas_Planos/INSTRUCOES.txt       Padrao de nomes para salvar os planos.

REQUISITOS E OBSERVACOES
------------------------
- MySQL 8.0.18 ou superior: necessario para EXPLAIN ANALYZE. O CHECK e aplicado
  a partir do MySQL 8.0.16.
- SQL Server 2016 SP1 ou superior recomendado, por usar CREATE OR ALTER PROCEDURE.
- O script SQL Server replica a estrutura e os dados para benchmark; as rotinas
  de negocio (Stored Function, Trigger e View) da Parte 1 continuam sendo
  implementadas no MySQL, conforme o enunciado.
- A fase "sem indices" significa SEM os tres indices compostos extras deste
  projeto. PK, UNIQUE e indices de apoio de FK permanecem, para manter a
  integridade e uma estrutura-base comparavel.
- Use bancos de teste limpos. As procedures completam as tabelas ate o alvo,
  mas nao apagam registros nem diminuem uma base ja maior.
- A carga massiva e de 325.000 clientes e 325.000 transacoes. Ela pode levar
  algum tempo e consumir memoria, CPU e armazenamento.

ORDEM DE EXECUCAO - MYSQL WORKBENCH
-----------------------------------
1. Conecte a um servidor MySQL 8.0.18+.
2. Execute MySQL/01_ddl_rotinas.sql.
3. Execute MySQL/03_dados_exemplo.sql.
4. Execute MySQL/02_consultas_dql.sql para validar as consultas da Parte 1.
5. Execute MySQL/04_benchmark_carga.sql para criar a procedure.
6. Cenario pequeno: CALL sp_gerar_base_financetec(100, 500);
7. Execute MySQL/08_validacao_ambiente.sql e confirme 100 clientes / 500 transacoes.
8. Execute MySQL/05_benchmark_sem_indices.sql. Registre tempos e planos.
9. Execute MySQL/06_criar_indices_otimizacao.sql e repita o benchmark pequeno.
10. Execute MySQL/07_remover_indices_otimizacao.sql.
11. Cenario massivo: CALL sp_gerar_base_financetec(325000, 325000);
12. Confirme as contagens com MySQL/08_validacao_ambiente.sql.
13. Execute MySQL/05_benchmark_sem_indices.sql e registre os resultados.
14. Execute MySQL/06_criar_indices_otimizacao.sql e repita o benchmark massivo.

ORDEM DE EXECUCAO - SQL SERVER MANAGEMENT STUDIO (SSMS)
--------------------------------------------------------
1. Conecte-se a uma instancia SQL Server de teste, com permissao para criar DB.
2. Execute SQLServer/01_estrutura_e_carga.sql.
3. Cenario pequeno: EXEC dbo.sp_gerar_base_financetec
      @TotalClientes=100, @TotalTransacoes=500;
4. Habilite Include Actual Execution Plan (Ctrl+M).
5. Execute SQLServer/05_validacao_ambiente.sql e confirme as contagens.
6. Execute SQLServer/02_benchmark_sem_indices.sql. Registre tempos, IO e planos.
7. Execute SQLServer/03_criar_indices_otimizacao.sql e repita o benchmark pequeno.
8. Execute SQLServer/04_remover_indices_otimizacao.sql.
9. Cenario massivo: EXEC dbo.sp_gerar_base_financetec
      @TotalClientes=325000, @TotalTransacoes=325000;
10. Confirme as contagens com SQLServer/05_validacao_ambiente.sql.
11. Execute SQLServer/02_benchmark_sem_indices.sql e registre os resultados.
12. Execute SQLServer/03_criar_indices_otimizacao.sql e repita o benchmark massivo.

CONSULTAS DE BENCHMARK
----------------------
A1 - SELECT * FROM tbl_clientes;
A2 - SELECT * FROM tbl_transacoes;
B1 - filtro por intervalo de data_hora com BETWEEN;
B2 - busca parcial por nome com LIKE '%Silva%';
C  - INNER JOIN clientes/transacoes + GROUP BY + ORDER BY SUM(valor) DESC.

COMO MEDIR COM JUSTICA
----------------------
- Rode MySQL e SQL Server na mesma maquina, um por vez, sem outras cargas
  concorrentes. Anote CPU, RAM, disco, sistema operacional e versoes dos SGBDs.
- Para cada consulta, tamanho e estado dos indices, faca pelo menos tres
  execucoes e use a mediana. A matriz tem campos separados para tempo do servidor
  e tempo do cliente; preencha ambos quando conseguir medir.
- Nao misture tempo do servidor com tempo de retorno/renderizacao do cliente.
  Registre as metricas separadamente, especialmente para SELECT *.
- No MySQL, EXPLAIN ANALYZE executa a consulta e informa tempo/linhas/loops dos
  iteradores. O SELECT adicional no script permite observar a entrega das linhas.
- No SQL Server, SET STATISTICS TIME ON registra tempos e SET STATISTICS IO ON
  registra leituras. Ctrl+M no SSMS habilita o plano de execucao real.
- Salve os planos antes e depois dos indices em Capturas_Planos; siga os nomes
  sugeridos no arquivo INSTRUCOES.txt.
- O predicado LIKE '%Silva%' com curinga no inicio geralmente nao permite um
  seek por prefixo em indice B-tree. Pode continuar havendo scan mesmo com
  indice por nome; isso deve ser discutido como resultado do otimizador.
- Indices podem reduzir leituras para filtros seletivos, mas aumentam espaco e
  o custo de INSERT/UPDATE/DELETE. Compare tambem o custo de construir os indices.

ESTADO HONESTO DA ENTREGA
-------------------------
A pesquisa tecnica, scripts SQL para os dois SGBDs, procedures de carga, consultas,
indices, matriz CSV e relatorio foram preparados. Os tempos reais, leituras e
planos nao foram executados nesta sessao, pois nao ha instancias MySQL/SQL Server
locais disponiveis. Esses resultados e capturas precisam ser obtidos no seu PC;
nao foram inventados nem preenchidos com numeros estimados.

O relatorio tambem corrige um ponto tecnico: MySQL 8.0.18+ possui Hash Join em
condicoes elegiveis. Portanto, a comparacao deve observar o algoritmo efetivamente
escolhido no plano, nao afirmar que o MySQL moderno nao implementa Hash Join.
