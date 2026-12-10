# FinanceTec — Projeto completo de Banco de Dados II

**RM:** 23211  
**Curso:** Técnico em Desenvolvimento de Sistemas / Informática — ETEC  
**Componente:** Banco de Dados II  
**Projeto:** Auditoria e Engenharia de Dados no Sistema de Crédito FinanceTec  
**Banco:** `db_financetec_23211`

Este repositório reúne os arquivos SQL, os scripts de benchmark para MySQL e SQL Server, o relatório técnico da Parte 2, a matriz para registrar medições e a aplicação web em PHP da Parte 3.

> **Estado da entrega:** os scripts e a aplicação foram preparados. A execução integrada depende do ambiente local do aluno. Os tempos de benchmark e os planos de execução reais precisam ser coletados no computador utilizado; não devem ser substituídos por valores estimados ou inventados.

---

## 1. Regras de individualização do RM 23211

As regras são calculadas a partir dos três últimos dígitos do RM:

| Variável | Dígito | Regra individual | Valor utilizado |
|---|---:|---|---:|
| D1 — antepenúltimo | 2 | Dígito par: bloquear transações acima de R$ 15.000,00 | **R$ 15.000,00** |
| D2 — penúltimo | 1 | (D2 + 3)% | **4%** |
| D3 — último | 1 | 300.000 + (D3 × 25.000) | **325.000 registros** |

O nome obrigatório do banco é `db_financetec_23211`.

**Interpretação do volume massivo utilizada nos scripts:** para permitir comparar as varreduras completas de `tbl_clientes` e `tbl_transacoes`, a meta D3 foi aplicada a cada tabela: **325.000 clientes e 325.000 transações**. O enunciado pode ser interpretado como volume total combinado; caso o professor determine essa interpretação, os parâmetros da procedure devem ser ajustados antes da carga.

---

## 2. Estrutura de pastas

```text
FinanceTec_Projeto_RM23211/
├── README.md
├── Parte1_Banco_MySQL/
│   ├── 01_ddl_rotinas.sql
│   ├── 02_consultas_dql.sql
│   ├── 03_dados_exemplo.sql
│   ├── 04_benchmark_carga.sql
│   ├── 05_benchmark_consultas.sql
│   ├── 06_indices_otimizacao.sql
│   ├── 07_testes_regras.sql
│   ├── README.txt
│   └── modelo_tempos_benchmark.csv
├── Parte2_Benchmark/
│   ├── README.txt
│   ├── MySQL/
│   ├── SQLServer/
│   ├── Capturas_Planos/
│   ├── Relatorio_Parte2_RM23211.docx
│   └── Matriz_Resultados_Benchmark.csv
└── Parte3_Integracao_Web/
    ├── index.php
    ├── nova_transacao.php
    ├── auditoria.php
    ├── benchmark_web.php
    ├── api_clientes.php
    ├── config.php
    ├── config.local.example.php
    ├── DEPENDENCIAS.sql
    ├── bootstrap.php
    ├── includes/
    ├── assets/
    └── README.md
```

A pasta `Parte2_Benchmark/MySQL` contém a cópia dos scripts-base e os arquivos específicos de comparação; utilize as instruções desta documentação para seguir a sequência sem executar cargas ou índices duplicados desnecessariamente.

---

## 3. Descrição das três partes

### Parte 1 — Engenharia do banco, rotinas e regras de negócio

Implementação no MySQL 8+ com InnoDB.

- `tbl_agencias`: cadastro de agências.
- `tbl_clientes`: dados dos clientes, score de crédito, situação da conta e agência vinculada.
- `tbl_tipos_operacao`: tipos PIX, TED, Empréstimo e Cartão e suas taxas-base.
- `tbl_transacoes`: operações financeiras, valores, taxa calculada, data e status de auditoria.
- `tbl_log_fraudes`: histórico das tentativas bloqueadas, registrado pela aplicação PHP.

Objetos programáveis:

- **Stored Function `fn_calcular_custo_operacao`:** recebe o valor e a taxa-base; soma a taxa administrativa individual de 4% à taxa-base e retorna o valor final da operação.
- **Trigger `trg_validar_transacao`:** executada antes de inserir transação. Bloqueia valores acima de R$ 15.000,00 e clientes com conta bloqueada, emitindo `SIGNAL SQLSTATE '45000'`. Nas operações permitidas, preenche `taxa_aplicada` com o resultado da Stored Function.
- **View `vw_operacoes_validas`:** exibe operações de clientes ativos com auditoria `Normal`, usando `WITH CASCADED CHECK OPTION`.
- **Consultas Q1 a Q6:** funções escalares, junções, `LEFT JOIN`, agregações com `HAVING`, CTE/subconsulta e consulta sobre a View.

#### Arquivos da Parte 1

| Arquivo | Finalidade |
|---|---|
| `01_ddl_rotinas.sql` | Criação do banco, tabelas, Function, Trigger e View. |
| `02_consultas_dql.sql` | Seis consultas analíticas Q1–Q6. |
| `03_dados_exemplo.sql` | Dados fictícios para validar o modelo e as regras. |
| `04_benchmark_carga.sql` | Procedure `sp_gerar_base_financetec` para aumentar o volume de dados. |
| `05_benchmark_consultas.sql` | Consultas de teste do pacote inicial. Para a comparação formal da Parte 2, prefira o script `Parte2_Benchmark/MySQL/05_benchmark_sem_indices.sql`. |
| `06_indices_otimizacao.sql` | Arquivo de índices do pacote inicial. Para o ciclo comparativo formal, utilize os arquivos `06_criar_indices_otimizacao.sql` e `07_remover_indices_otimizacao.sql` da pasta da Parte 2. |
| `07_testes_regras.sql` | Testes da Function, Trigger, View e log; comandos que devem falhar estão comentados para execução individual. |

### Parte 2 — Pesquisa orientada e benchmark de escala

Compara MySQL (InnoDB) e Microsoft SQL Server em dois tamanhos de base e em duas condições de índices: sem os índices compostos extras e com eles.

**Consultas de benchmark:**

- **A1:** `SELECT * FROM tbl_clientes`.
- **A2:** `SELECT * FROM tbl_transacoes`.
- **B1:** filtro de intervalo com `data_hora BETWEEN ...`.
- **B2:** busca parcial por nome usando `LIKE '%Silva%'`.
- **C:** `INNER JOIN` entre clientes e transações, com `GROUP BY` e `ORDER BY SUM(valor) DESC`.

**Carga de dados:** as procedures completam as tabelas até os valores informados; elas não apagam dados e não reduzem uma base já maior. A procedure do MySQL insere em lotes de até 1.000 linhas; a procedure T-SQL utiliza lotes de até 10.000 linhas.

**Índices compostos adicionados para a otimização:**

| Tabela | Colunas do índice | Objetivo principal |
|---|---|---|
| `tbl_clientes` | `(nome, id_agencia)` | Apoiar consultas por nome e informações de agência. |
| `tbl_transacoes` | `(data_hora, id_cliente)` | Apoiar filtro por intervalo de data e relacionamento com cliente. |
| `tbl_transacoes` | `(id_cliente, valor)` | Apoiar junção por cliente e leitura do valor para agregação. |

A fase chamada **“sem índices”** significa sem esses três índices compostos adicionais. As chaves primárias, restrições `UNIQUE` e índices necessários para as chaves estrangeiras permanecem ativos para manter a integridade referencial.

**Observação técnica:** o padrão `LIKE '%Silva%'`, com curinga no início, normalmente não permite uma busca eficiente por prefixo em índice B-tree. É válido que o otimizador continue escolhendo uma varredura; isso deve ser registrado e explicado no relatório. Além disso, MySQL 8.0.18+ possui Hash Join em condições elegíveis. A comparação deve observar os algoritmos escolhidos nos planos reais, sem afirmar que o MySQL moderno não implementa Hash Join.

#### Arquivos principais da Parte 2

Na pasta `Parte2_Benchmark/MySQL`:

- `04_benchmark_carga.sql`: cria a procedure de carga MySQL.
- `05_benchmark_sem_indices.sql`: executa os testes A1, A2, B1, B2 e C e inclui `EXPLAIN ANALYZE`.
- `06_criar_indices_otimizacao.sql`: cria os índices compostos.
- `07_remover_indices_otimizacao.sql`: remove os índices compostos adicionais.
- `08_validacao_ambiente.sql`: confere versão, contagens e índices.

Na pasta `Parte2_Benchmark/SQLServer`:

- `01_estrutura_e_carga.sql`: cria a estrutura de benchmark e a procedure T-SQL.
- `02_benchmark_sem_indices.sql`: executa os testes e ativa `STATISTICS TIME` e `STATISTICS IO`.
- `03_criar_indices_otimizacao.sql`: cria os índices compostos adicionais.
- `04_remover_indices_otimizacao.sql`: remove os índices compostos adicionais.
- `05_validacao_ambiente.sql`: confere versão, edição, contagens e índices.

O script SQL Server prepara a estrutura e os dados para a comparação de desempenho. As rotinas de negócio da Parte 1 (Stored Function, Trigger e View) são implementadas no MySQL, conforme a organização definida para o projeto.

Arquivos complementares:

- `Relatorio_Parte2_RM23211.docx`: fundamentação técnica, metodologia e espaços para completar análise com medições reais.
- `Matriz_Resultados_Benchmark.csv`: matriz para registrar execuções, medianas, CPU, leituras, linhas e arquivos dos planos.
- `Capturas_Planos/INSTRUCOES.txt`: padrão sugerido de organização dos planos.

### Parte 3 — Integração Web em PHP e tratamento de exceções

Aplicação procedural em PHP com MySQLi, HTML5 e CSS3.

- **`nova_transacao.php` — Terminal de Transações:** formulário com seleção dinâmica de cliente e tipo de operação; envia o INSERT ao MySQL; captura a exceção `SQLSTATE 45000`; mostra a mensagem retornada pelo banco em alerta vermelho e registra a tentativa em `tbl_log_fraudes` dentro do `catch`.
- **`auditoria.php` — Painel de Auditoria:** exibe resultados das consultas Q2, Q4 e Q6 e as tentativas bloqueadas registradas em `tbl_log_fraudes`.
- **`benchmark_web.php` — Monitor de Performance:** permite pesquisar clientes pelo nome e utiliza `microtime(true)` para medir o tempo entre a preparação da consulta e a leitura dos resultados pelo PHP. O tempo exibido é de ponta a ponta entre PHP/MySQL, incluindo transferência e leitura dos resultados; não é exclusivamente o tempo interno de CPU do servidor.
- **`api_clientes.php`:** endpoint usado para pesquisa dinâmica de clientes.
- **`index.php`:** página inicial/navegação.
- **`config.php` e `config.local.example.php`:** configuração de conexão.
- **`DEPENDENCIAS.sql`:** consulta para conferir tabelas, View, Function, Trigger e índices necessários.

---

## 4. Requisitos de ambiente

### MySQL

- MySQL **8.0.16 ou superior** para aplicação das restrições `CHECK`.
- MySQL **8.0.18 ou superior** para `EXPLAIN ANALYZE` no benchmark.
- Engine InnoDB.
- MySQL Workbench recomendado.

### SQL Server

- SQL Server 2016 SP1 ou superior recomendado para os recursos usados nos scripts.
- SQL Server Management Studio (SSMS).
- Permissão para criar banco de dados, tabelas, procedures e índices.

### PHP / servidor web

- PHP **8.1.2 ou superior**.
- Extensão `mysqli` habilitada e suporte `mysqlnd` para `get_result()`.
- Apache, Nginx ou servidor PHP local (XAMPP, WAMP ou Laragon).
- Navegador atualizado.

---

## 5. Ordem de execução recomendada

### 5.1 Preparação da Parte 1 no MySQL Workbench

1. Conecte-se ao MySQL e abra `Parte1_Banco_MySQL/01_ddl_rotinas.sql`.
2. Execute o script. Ele cria `db_financetec_23211`, as cinco tabelas e os objetos programáveis.
3. Execute `Parte1_Banco_MySQL/03_dados_exemplo.sql` para inserir registros fictícios.
4. Execute `Parte1_Banco_MySQL/02_consultas_dql.sql` e confira as seis consultas.
5. Execute `Parte1_Banco_MySQL/07_testes_regras.sql`. Para os casos de erro, descomente e execute cada comando separadamente, conforme os comentários do arquivo.
6. Guarde evidências da Function, Trigger, View e consultas.

### 5.2 Benchmark no MySQL

Realize os cenários nesta ordem para separar medições pequenas e massivas:

1. Execute `Parte2_Benchmark/MySQL/04_benchmark_carga.sql` para criar a procedure.
2. Gere a base pequena:

   ```sql
   CALL sp_gerar_base_financetec(100, 500);
   ```

3. Execute `Parte2_Benchmark/MySQL/08_validacao_ambiente.sql` e confirme 100 clientes e 500 transações.
4. Sem os três índices compostos adicionais, execute `Parte2_Benchmark/MySQL/05_benchmark_sem_indices.sql`. Registre os resultados e salve os planos/saídas.
5. Execute `Parte2_Benchmark/MySQL/06_criar_indices_otimizacao.sql` e repita o benchmark para o cenário pequeno.
6. Depois de registrar os resultados, execute `Parte2_Benchmark/MySQL/07_remover_indices_otimizacao.sql` para voltar à fase-base.
7. Gere a base massiva individual:

   ```sql
   CALL sp_gerar_base_financetec(325000, 325000);
   ```

8. Confirme as contagens com `08_validacao_ambiente.sql`.
9. Execute o benchmark sem índices compostos adicionais e registre os resultados.
10. Crie os índices com `06_criar_indices_otimizacao.sql` e repita o benchmark massivo.

A procedure completa as tabelas até o total solicitado. Se elas já tiverem registros suficientes, a procedure não apagará dados nem diminuirá a quantidade.

### 5.3 Benchmark no SQL Server Management Studio

1. Conecte-se a uma instância de SQL Server de teste com permissão para criar banco.
2. Execute `Parte2_Benchmark/SQLServer/01_estrutura_e_carga.sql`.
3. Gere o cenário pequeno:

   ```sql
   EXEC dbo.sp_gerar_base_financetec
       @TotalClientes = 100,
       @TotalTransacoes = 500;
   ```

4. Execute `05_validacao_ambiente.sql` e confirme as contagens.
5. No SSMS, habilite **Include Actual Execution Plan** com `Ctrl+M`.
6. Execute `02_benchmark_sem_indices.sql`; salve os planos e registre `STATISTICS TIME` e `STATISTICS IO`.
7. Execute `03_criar_indices_otimizacao.sql` e repita o benchmark pequeno.
8. Execute `04_remover_indices_otimizacao.sql` antes de medir o cenário massivo sem os índices adicionais.
9. Gere a base massiva:

   ```sql
   EXEC dbo.sp_gerar_base_financetec
       @TotalClientes = 325000,
       @TotalTransacoes = 325000;
   ```

10. Confirme as contagens, execute o benchmark sem índices compostos adicionais, registre os resultados, crie os índices e repita os testes.

### 5.4 Configuração e execução da aplicação PHP

1. Certifique-se de que o banco MySQL foi criado e que a Parte 1 foi executada.
2. Conclua os testes de benchmark e, ao finalizar a comparação, mantenha criados os índices da Parte 2 para cumprir a dependência da Parte 3.
3. Execute o arquivo `Parte3_Integracao_Web/DEPENDENCIAS.sql` e confira tabelas, View, Function, Trigger e índices.
4. Copie `Parte3_Integracao_Web/config.local.example.php` para `Parte3_Integracao_Web/config.local.php`.
5. Edite `config.local.php` com host, porta, banco, usuário e senha locais do MySQL. Exemplo para XAMPP padrão:

   ```php
   <?php
   return [
       'host' => '127.0.0.1',
       'port' => 3306,
       'database' => 'db_financetec_23211',
       'username' => 'root',
       'password' => '',
       'charset' => 'utf8mb4',
   ];
   ```

6. Copie a pasta `Parte3_Integracao_Web` para a pasta pública do servidor. Exemplo XAMPP: `C:\xampp\htdocs\FinanceTec_Web_RM23211`.
7. Inicie Apache e MySQL no XAMPP e abra `http://localhost/FinanceTec_Web_RM23211/`.

O arquivo `config.local.php` é local e pode conter credenciais. Não o publique nem o inclua em ZIPs compartilhados.

---

## 6. Testes funcionais da aplicação web

Faça os testes abaixo depois de preparar o banco:

1. **Transação permitida:** selecione um cliente ativo, escolha PIX e informe `1000.00`. A aplicação deve confirmar a operação.
2. **Excesso do limite:** selecione um cliente ativo e informe `15001.00`. A Trigger deverá retornar `SQLSTATE 45000`; a página deverá exibir a mensagem do MySQL em alerta vermelho; a tentativa deverá ser registrada em `tbl_log_fraudes`.
3. **Conta bloqueada:** selecione um cliente com `status_conta = 'Bloqueada'` e tente inserir uma operação de valor permitido, por exemplo `500.00`. A Trigger deverá bloquear a operação e o PHP deverá registrar o evento no log.
4. **Auditoria:** abra `auditoria.php` e confira Q2, Q4, Q6 e a listagem de tentativas bloqueadas.
5. **Monitor web:** abra `benchmark_web.php`, pesquise `Silva` e confira o tempo exibido em milissegundos. Para esse teste representar a escala individual, execute-o depois da carga massiva.

A Trigger cancela a inserção original quando emite `SIGNAL`. Por esse motivo, a aplicação PHP registra a tentativa no `catch`, em uma instrução separada. O SQL de teste isolado da Parte 1 não gera automaticamente log, a menos que a tentativa seja feita pela aplicação ou que o log seja inserido manualmente.

---

## 7. Como coletar e registrar o benchmark corretamente

- Execute MySQL e SQL Server na mesma máquina, um por vez, sem outras cargas pesadas concorrentes.
- Registre CPU/processador, núcleos, memória RAM, sistema operacional, tipo de armazenamento e versões/edições dos SGBDs.
- Para cada consulta, cenário e condição de índice, faça **pelo menos três execuções** e calcule a mediana.
- Preencha `Parte2_Benchmark/Matriz_Resultados_Benchmark.csv` com tempos, CPU, leituras lógicas/físicas, linhas retornadas e referência ao plano salvo.
- Separe tempo do servidor e tempo do cliente. Especialmente em `SELECT *`, a transferência e a renderização de muitas linhas podem pesar no tempo do cliente.
- No MySQL, `EXPLAIN ANALYZE` executa a consulta e apresenta tempos, linhas e loops dos iteradores.
- No SQL Server, `SET STATISTICS TIME ON` registra tempos; `SET STATISTICS IO ON` registra leituras. O plano real é habilitado no SSMS com `Ctrl+M`.
- Salve os planos dentro de `Parte2_Benchmark/Capturas_Planos`, com nomes que identifiquem SGBD, tamanho, estado de índices e teste.
- Atualize o relatório DOCX depois de preencher a matriz, explicando as diferenças observadas e não apenas indicando qual SGBD foi mais rápido.

A matriz contém as combinações de SGBD, cenário pequeno/massivo, índices sem/com e testes A1, A2, B1, B2 e C. Os campos de tempos e planos devem ser preenchidos a partir das execuções locais.

---

## 8. Evidências recomendadas para o relatório final

### Parte 1

- Print do banco `db_financetec_23211` e das cinco tabelas.
- Print da execução da Function e resultado calculado.
- Print da Trigger bloqueando transação acima de R$ 15.000,00 com erro `SQLSTATE 45000`.
- Print da tentativa com cliente bloqueado.
- Print da View e da falha de atualização causada pelo `WITH CHECK OPTION`.
- Prints ou resultados das seis consultas Q1–Q6.

### Parte 2

- Contagens de 100 clientes/500 transações em cada SGBD.
- Contagens de 325.000 clientes/325.000 transações em cada SGBD.
- Planos MySQL (`EXPLAIN ANALYZE`) antes e depois dos índices para A1, A2, B1, B2 e C.
- Planos reais do SQL Server antes e depois dos índices para os mesmos testes.
- Saídas de `STATISTICS TIME` e `STATISTICS IO`.
- Matriz CSV preenchida com pelo menos três execuções e medianas.
- Relatório técnico com análise final baseada nas medições reais.

### Parte 3

- Print do terminal com uma transação permitida.
- Print do alerta vermelho com a mensagem da Trigger para transação bloqueada.
- Print da tentativa registrada em `tbl_log_fraudes`.
- Print do painel de auditoria exibindo Q2, Q4 e Q6.
- Print do monitor web exibindo o termo pesquisado e o tempo medido.

---

## 9. Observações e cuidados técnicos

- Use um banco de teste. A criação de objetos e a carga massiva podem consumir recursos e espaço em disco.
- A procedure de carga completa os totais e não limpa as tabelas. Para reiniciar do zero, faça backup e recrie o banco conscientemente; não execute comandos de exclusão sem compreender seus efeitos.
- A taxa aplicada na Function é o valor final da operação, conforme a implementação e os comentários dos scripts.
- O índice B-tree por nome pode não acelerar `LIKE '%Silva%'` por causa do curinga inicial. Registre o plano escolhido pelo otimizador.
- Não conclua que o MySQL atual não possui Hash Join: MySQL 8.0.18+ tem Hash Join em condições elegíveis. A avaliação correta é verificar o algoritmo de junção escolhido no plano real.
- Os índices podem melhorar leituras seletivas, mas ocupam espaço e aumentam o custo de operações de escrita.
- Não exponha credenciais do banco em prints, relatórios, repositórios ou arquivos ZIP públicos.

---

## 10. Solução rápida de problemas

| Problema | Verificações |
|---|---|
| PHP não conecta ao MySQL | Confira se o serviço MySQL está ativo, host/porta, usuário/senha e banco em `config.local.php`; verifique se `mysqli` está habilitado. |
| `Unknown database db_financetec_23211` | Execute `01_ddl_rotinas.sql` no MySQL antes de abrir a aplicação. |
| Function, Trigger ou View não encontrada | Reexecute o script da Parte 1 e rode `DEPENDENCIAS.sql`. |
| Lista de clientes/tipos vazia | Execute `03_dados_exemplo.sql` e confirme se as tabelas possuem dados. |
| `EXPLAIN ANALYZE` não reconhecido | Confirme que está usando MySQL 8.0.18 ou superior. |
| `CHECK` não é aplicado | Confirme MySQL 8.0.16 ou superior. |
| Procedure de carga informa falta de agência ou tipos | Execute os dados de exemplo e confirme os quatro tipos com IDs 1 a 4. |
| Erro de chave estrangeira no log | O `id_cliente` precisa corresponder a um cliente existente. Faça os testes pelo formulário selecionando um cliente cadastrado. |
| Página PHP apresenta erro de `get_result()` | Verifique se a instalação PHP usa `mysqlnd` e se a extensão `mysqli` está habilitada. |

---

## 11. Referências técnicas usadas na pesquisa da Parte 2

- Oracle — MySQL 8.4 Reference Manual: InnoDB Buffer Pool: <https://dev.mysql.com/doc/refman/8.4/en/innodb-buffer-pool.html>
- Oracle — MySQL 8.4 Reference Manual: EXPLAIN Statement: <https://dev.mysql.com/doc/refman/8.4/en/explain.html>
- Oracle — MySQL 8.4 Reference Manual: Hash Join Optimization: <https://dev.mysql.com/doc/refman/8.4/en/hash-joins.html>
- Oracle — MySQL 8.4 Reference Manual: Clustered and Secondary Indexes: <https://dev.mysql.com/doc/refman/8.4/en/innodb-index-types.html>
- Microsoft — Query Processing Architecture Guide: <https://learn.microsoft.com/en-us/sql/relational-databases/query-processing-architecture-guide>
- Microsoft — Read Data Pages in the Database Engine: <https://learn.microsoft.com/en-us/sql/relational-databases/reading-pages>
- Microsoft — Clustered and Nonclustered Indexes: <https://learn.microsoft.com/en-us/sql/relational-databases/indexes/clustered-and-nonclustered-indexes-described>
- Microsoft — SET STATISTICS TIME: <https://learn.microsoft.com/en-us/sql/t-sql/statements/set-statistics-time-transact-sql>
- Microsoft — Display an Actual Execution Plan: <https://learn.microsoft.com/en-us/sql/relational-databases/performance/display-an-actual-execution-plan>
- Microsoft — Cost Threshold for Parallelism: <https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/configure-the-cost-threshold-for-parallelism-server-configuration-option>
- Oracle — MySQL Thread Pool: <https://dev.mysql.com/doc/refman/8.4/en/thread-pool.html>
- Oracle — MySQL Range Optimization: <https://dev.mysql.com/doc/refman/8.0/en/range-optimization.html>

---

**FinanceTec — RM 23211 | Banco de Dados II | ETEC**
