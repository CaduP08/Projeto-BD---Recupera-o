# FinanceTec — Integração Web PHP (RM 23211)

Aplicação acadêmica para a Parte 3 do projeto de Banco de Dados II. Foi preparada para o banco `db_financetec_23211` e para as regras individuais do RM 23211:

- D1 = 2: bloqueio de transações acima de **R$ 15.000,00**.
- D2 = 1: taxa administrativa individual de **4%** (calculada pela Stored Function no MySQL).
- D3 = 1: base massiva prevista de **325.000 clientes e 325.000 transações**.

## 1. Requisitos

- PHP 8.1.2 ou superior.
- Extensão PHP `mysqli` habilitada (com `mysqlnd`, para `get_result()` nas telas de seleção e auditoria).
- MySQL 8.0.16 ou superior; MySQL 8.0.18+ é recomendado para manter compatibilidade com o benchmark da Parte 2.
- Apache/Nginx ou servidor PHP local (XAMPP, WAMP, Laragon, etc.).

## 2. Preparar o banco

Antes de abrir a aplicação, crie e prepare o banco no MySQL Workbench:

1. Execute `01_ddl_rotinas.sql` da Parte 1.
2. Execute `03_dados_exemplo.sql` para inserir agências, clientes e tipos de operação fictícios.
3. Depois de finalizar os testes da Parte 2 sem índices adicionais, execute `06_criar_indices_otimizacao.sql` da pasta MySQL da Parte 2.
4. Para o benchmark web com volume massivo, crie a procedure executando `04_benchmark_carga.sql` e chame:

   ```sql
   CALL sp_gerar_base_financetec(325000, 325000);
   ```

   O terminal e a auditoria funcionam com a base de exemplo; o módulo de benchmark fica mais representativo depois da carga massiva.

Os scripts SQL são entregues nos pacotes das Partes 1 e 2. Esta pasta contém a aplicação PHP e não substitui aqueles scripts.

## 3. Configurar a conexão

1. Copie `config.local.example.php` para `config.local.php`.
2. Abra `config.local.php` e ajuste host, porta, usuário e senha do MySQL.
3. O banco deve se chamar `db_financetec_23211`.

Exemplo para XAMPP com configuração padrão local:

```php
return [
    'host' => '127.0.0.1',
    'port' => 3306,
    'database' => 'db_financetec_23211',
    'username' => 'root',
    'password' => '',
    'charset' => 'utf8mb4',
];
```

Também é possível configurar as variáveis de ambiente `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` e `DB_PASS`. O arquivo `config.local.php` tem precedência sobre os valores padrão.

## 4. Executar a aplicação

Copie a pasta `FinanceTec_Web_RM23211` para a pasta pública do servidor web, por exemplo:

- XAMPP: `C:\xampp\htdocs\FinanceTec_Web_RM23211`
- Laragon: `C:\laragon\www\FinanceTec_Web_RM23211`

Inicie Apache e MySQL e abra:

```text
http://localhost/FinanceTec_Web_RM23211/
```

## 5. Módulos entregues

### Módulo 1 — `nova_transacao.php`

- Formulário HTML com `select` de clientes e tipos de operação carregados dinamicamente do banco.
- Busca dinâmica de clientes pela rota `api_clientes.php`, útil quando a base tem centenas de milhares de clientes.
- INSERT parametrizado com MySQLi.
- Não duplica a regra do limite em PHP: a Trigger `trg_validar_transacao` é responsável por autorizar ou bloquear a operação.
- Captura `mysqli_sql_exception`, identifica `SQLSTATE 45000` e exibe a mensagem devolvida pelo MySQL em alerta vermelho.
- No bloco `catch`, grava `id_cliente`, `valor_tentado`, `motivo`, data automática e `CURRENT_USER()` em `tbl_log_fraudes`. O log é feito em uma nova instrução porque a Trigger cancelou o INSERT original.

### Módulo 2 — `auditoria.php`

- Q2: `INNER JOIN` nas quatro tabelas, filtros `BETWEEN` e `IN`.
- Q4: `COUNT`, `SUM`, `AVG`, `MAX`, `GROUP BY` e `HAVING AVG(...) > 2000`.
- Q6: consulta à `vw_operacoes_validas` aplicando `fn_calcular_custo_operacao`.
- Exibe as últimas 100 tentativas registradas em `tbl_log_fraudes`.

### Módulo 3 — `benchmark_web.php`

- Campo de pesquisa por parte do nome, usando `LIKE '%termo%'`.
- Mede com `microtime(true)` o intervalo desde a preparação da consulta até o PHP ler todas as linhas retornadas.
- Mostra o tempo em milissegundos, total encontrado e amostra de até 100 linhas.
- O tempo é de ponta a ponta (PHP/MySQL, transferência e leitura do resultado), não somente o tempo interno de CPU do servidor MySQL.

## 6. Testes funcionais sugeridos

Execute os testes na ordem abaixo:

1. **Transação permitida:** selecione um cliente ativo, tipo PIX e valor `1000.00`. Deve aparecer confirmação e a operação deverá surgir na auditoria Q6.
2. **Excesso de limite:** selecione um cliente ativo e informe `15001.00`. A Trigger deverá disparar `SQLSTATE 45000`, a página deverá exibir a mensagem do banco em vermelho e a tentativa deverá aparecer no log de fraudes.
3. **Conta bloqueada:** selecione um cliente com status `Bloqueada` (o conjunto de exemplo inclui Diego Santos) e tente `500.00`. A Trigger deverá bloquear e o PHP deverá gravar a tentativa no log.
4. **Benchmark:** na base massiva, pesquise `Silva` em `benchmark_web.php`. O sistema mede o resultado completo, mas apresenta no máximo 100 linhas para manter a página leve.

## 7. Observações técnicas

- `tbl_log_fraudes` exige uma chave estrangeira para um cliente existente; por isso, a tela grava o log de tentativas feitas com clientes selecionados do banco.
- `LIKE '%termo%'` normalmente não aproveita um índice B-tree de nome para fazer busca por prefixo, pois há curinga no início. A intenção é permitir a observação do comportamento da busca parcial no cenário de benchmark.
- O índice criado na Parte 2 (`idx_clientes_nome_agencia`) pode ajudar outras consultas sobre nome/agência, mas não garante `index seek` para o padrão com curinga inicial.
- A aplicação utiliza consultas preparadas, escape de saída HTML e token CSRF no formulário de inserção.
- Não inclua `config.local.php` em entregas públicas: ele pode conter a senha do banco.

## 8. Estrutura de arquivos

```text
FinanceTec_Web_RM23211/
├── index.php
├── nova_transacao.php
├── auditoria.php
├── benchmark_web.php
├── api_clientes.php
├── config.php
├── config.local.example.php
├── bootstrap.php
├── includes/
│   └── layout.php
├── assets/
│   └── style.css
└── README.md
```
