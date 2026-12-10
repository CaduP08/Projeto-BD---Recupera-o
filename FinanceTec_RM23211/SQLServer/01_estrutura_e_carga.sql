/* =====================================================================
   FINANCETEC - SQL SERVER: ESTRUTURA E CARGA DE DADOS PARA BENCHMARK
   RM 23211 | D1=2 | D2=1 | D3=1
   Banco: db_financetec_23211

   Objetivo:
   - Reproduzir no SQL Server as tabelas da Parte 1 para comparacao.
   - Preparar os mesmos dados-semente usados no MySQL.
   - Criar uma procedure com WHILE e lotes de ate 10.000 linhas.
   - Permitir os dois cenarios: 100 clientes/500 transacoes e
     325.000 clientes/325.000 transacoes.

   Observacoes:
   - Execute em uma instancia SQL Server de teste, com permissao para
     criar banco e objetos.
   - A procedure completa as tabelas ate o total informado; nao apaga
     dados existentes. Execute em banco limpo para resultados reproduziveis.
   - A taxa individual de 4% e somada a taxa-base por tipo, como no MySQL.
   - O SQL Server nao recebe aqui a Trigger da Parte 1: este arquivo
     replica a estrutura e os dados necessarios ao benchmark comparativo.
   ===================================================================== */

USE master;
GO
IF DB_ID(N'db_financetec_23211') IS NULL
BEGIN
    CREATE DATABASE db_financetec_23211 COLLATE Latin1_General_100_CI_AI_SC;
END;
GO
USE db_financetec_23211;
GO

/* 1. Estrutura equivalente a Parte 1 */
IF OBJECT_ID(N'dbo.tbl_log_fraudes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbl_log_fraudes
    (
        id_log INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_tbl_log_fraudes PRIMARY KEY CLUSTERED,
        id_cliente INT NOT NULL,
        valor_tentado DECIMAL(15,2) NOT NULL,
        motivo NVARCHAR(255) NOT NULL,
        data_tentativa DATETIME2(0) NOT NULL CONSTRAINT DF_log_data DEFAULT SYSDATETIME(),
        usuario_mysql NVARCHAR(288) NOT NULL,
        CONSTRAINT CK_log_valor CHECK (valor_tentado > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.tbl_agencias', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbl_agencias
    (
        id INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_tbl_agencias PRIMARY KEY CLUSTERED,
        codigo_agencia VARCHAR(10) NOT NULL,
        cidade NVARCHAR(100) NOT NULL,
        uf CHAR(2) NOT NULL,
        CONSTRAINT UQ_tbl_agencias_codigo UNIQUE NONCLUSTERED (codigo_agencia),
        CONSTRAINT CK_tbl_agencias_uf CHECK (LEN(uf) = 2)
    );
END;
GO

IF OBJECT_ID(N'dbo.tbl_clientes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbl_clientes
    (
        id INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_tbl_clientes PRIMARY KEY CLUSTERED,
        cpf VARCHAR(14) NOT NULL,
        nome NVARCHAR(120) NOT NULL,
        email VARCHAR(150) NOT NULL,
        score_credito SMALLINT NOT NULL,
        status_conta NVARCHAR(10) NOT NULL CONSTRAINT DF_clientes_status DEFAULT N'Ativa',
        id_agencia INT NOT NULL,
        CONSTRAINT UQ_tbl_clientes_cpf UNIQUE NONCLUSTERED (cpf),
        CONSTRAINT CK_tbl_clientes_score CHECK (score_credito BETWEEN 0 AND 1000),
        CONSTRAINT CK_tbl_clientes_status CHECK (status_conta IN (N'Ativa', N'Bloqueada')),
        CONSTRAINT FK_cliente_agencia FOREIGN KEY (id_agencia)
            REFERENCES dbo.tbl_agencias(id) ON DELETE NO ACTION ON UPDATE CASCADE
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_log_cliente')
    ALTER TABLE dbo.tbl_log_fraudes
        ADD CONSTRAINT FK_log_cliente FOREIGN KEY (id_cliente)
        REFERENCES dbo.tbl_clientes(id) ON DELETE NO ACTION ON UPDATE CASCADE;
GO

IF OBJECT_ID(N'dbo.tbl_tipos_operacao', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbl_tipos_operacao
    (
        id INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_tbl_tipos_operacao PRIMARY KEY CLUSTERED,
        descricao NVARCHAR(20) NOT NULL,
        taxa_base DECIMAL(5,2) NOT NULL CONSTRAINT DF_tipos_taxa DEFAULT 0.00,
        CONSTRAINT CK_tbl_tipos_descricao CHECK (descricao IN (N'PIX', N'TED', N'Empréstimo', N'Cartão')),
        CONSTRAINT CK_tbl_tipos_taxa CHECK (taxa_base >= 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.tbl_transacoes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbl_transacoes
    (
        id INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_tbl_transacoes PRIMARY KEY CLUSTERED,
        id_cliente INT NOT NULL,
        id_tipo INT NOT NULL,
        valor DECIMAL(15,2) NOT NULL,
        taxa_aplicada DECIMAL(15,2) NOT NULL CONSTRAINT DF_transacoes_taxa DEFAULT 0.00,
        data_hora DATETIME2(0) NOT NULL CONSTRAINT DF_transacoes_data DEFAULT SYSDATETIME(),
        status_auditoria NVARCHAR(10) NOT NULL CONSTRAINT DF_transacoes_auditoria DEFAULT N'Normal',
        CONSTRAINT CK_tbl_transacoes_valor CHECK (valor > 0),
        CONSTRAINT CK_tbl_transacoes_auditoria CHECK (status_auditoria IN (N'Normal', N'Suspeita', N'Bloqueada')),
        CONSTRAINT FK_transacao_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.tbl_clientes(id) ON DELETE NO ACTION ON UPDATE CASCADE,
        CONSTRAINT FK_transacao_tipo FOREIGN KEY (id_tipo)
            REFERENCES dbo.tbl_tipos_operacao(id) ON DELETE NO ACTION ON UPDATE CASCADE
    );
END;
GO

/* SQL Server nao cria automaticamente indice para toda FK.
   Criamos os dois indices simples para que a base de comparacao tenha
   suporte referencial semelhante aos indices que o InnoDB cria/usa. */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.tbl_transacoes') AND name = N'IX_tbl_transacoes_id_cliente_FK')
    CREATE NONCLUSTERED INDEX IX_tbl_transacoes_id_cliente_FK ON dbo.tbl_transacoes(id_cliente);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.tbl_transacoes') AND name = N'IX_tbl_transacoes_id_tipo_FK')
    CREATE NONCLUSTERED INDEX IX_tbl_transacoes_id_tipo_FK ON dbo.tbl_transacoes(id_tipo);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.tbl_clientes') AND name = N'IX_tbl_clientes_id_agencia_FK')
    CREATE NONCLUSTERED INDEX IX_tbl_clientes_id_agencia_FK ON dbo.tbl_clientes(id_agencia);
GO

/* 2. Dados de referencia iguais aos do script MySQL */
IF NOT EXISTS (SELECT 1 FROM dbo.tbl_agencias WHERE codigo_agencia = 'AG001')
    INSERT INTO dbo.tbl_agencias (codigo_agencia, cidade, uf) VALUES ('AG001', N'Sao Paulo', 'SP');
IF NOT EXISTS (SELECT 1 FROM dbo.tbl_agencias WHERE codigo_agencia = 'AG002')
    INSERT INTO dbo.tbl_agencias (codigo_agencia, cidade, uf) VALUES ('AG002', N'Campinas', 'SP');
IF NOT EXISTS (SELECT 1 FROM dbo.tbl_agencias WHERE codigo_agencia = 'AG003')
    INSERT INTO dbo.tbl_agencias (codigo_agencia, cidade, uf) VALUES ('AG003', N'Santos', 'SP');
GO

IF NOT EXISTS (SELECT 1 FROM dbo.tbl_tipos_operacao WHERE id = 1)
    INSERT INTO dbo.tbl_tipos_operacao (descricao, taxa_base) VALUES
    (N'PIX', 0.50), (N'TED', 1.00), (N'Empréstimo', 2.00), (N'Cartão', 1.50);
GO

/* Clientes de exemplo. A ordem garante IDs 1 a 6 em banco recem-criado. */
IF NOT EXISTS (SELECT 1 FROM dbo.tbl_clientes WHERE cpf = '12345678901')
BEGIN
    INSERT INTO dbo.tbl_clientes
        (cpf, nome, email, score_credito, status_conta, id_agencia)
    VALUES
        ('12345678901', N'Ana Silva', 'ana.silva@example.test', 850, N'Ativa', 1),
        ('23456789012', N'Bruno Souza', 'bruno.souza@example.test', 720, N'Ativa', 1),
        ('34567890123', N'Carla Lima', 'carla.lima@example.test', 920, N'Ativa', 2),
        ('45678901234', N'Diego Santos', 'diego.santos@example.test', 430, N'Bloqueada', 2),
        ('56789012345', N'Elisa Silva', 'elisa.silva@example.test', 670, N'Ativa', 3),
        ('67890123456', N'Felipe Rocha', 'felipe.rocha@example.test', 790, N'Ativa', 3);
END;
GO

/* Sete transacoes de exemplo, com taxa_aplicada = valor + (taxa_base + 4%). */
IF NOT EXISTS (SELECT 1 FROM dbo.tbl_transacoes WHERE id = 1)
BEGIN
    INSERT INTO dbo.tbl_transacoes
        (id_cliente, id_tipo, valor, taxa_aplicada, data_hora, status_auditoria)
    VALUES
        (1, 1, 3500.00, 3657.50, '2026-12-01T09:00:00', N'Normal'),
        (2, 1, 3000.00, 3135.00, '2026-12-01T10:15:00', N'Normal'),
        (1, 2, 4200.00, 4410.00, '2026-12-02T11:30:00', N'Normal'),
        (2, 3, 9200.00, 9752.00, '2026-12-03T13:45:00', N'Normal'),
        (3, 1, 2100.00, 2194.50, '2026-12-04T14:00:00', N'Normal'),
        (3, 2, 3800.00, 3990.00, '2026-12-05T15:20:00', N'Normal'),
        (5, 4, 2800.00, 2954.00, '2026-12-06T16:10:00', N'Normal');
END;
GO

/* 3. Procedure de carga com WHILE e lotes de 10.000 linhas. */
CREATE OR ALTER PROCEDURE dbo.sp_gerar_base_financetec
    @TotalClientes INT,
    @TotalTransacoes INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @TotalClientes <= 0 OR @TotalTransacoes <= 0
        THROW 50001, 'Informe quantidades maiores que zero para clientes e transacoes.', 1;

    DECLARE @AgenciaId INT = (SELECT MIN(id) FROM dbo.tbl_agencias);
    DECLARE @TiposOk INT = (SELECT COUNT(*) FROM dbo.tbl_tipos_operacao WHERE id IN (1,2,3,4));

    IF @AgenciaId IS NULL
        THROW 50002, 'Cadastre ao menos uma agencia antes de gerar a base.', 1;
    IF @TiposOk <> 4
        THROW 50003, 'Cadastre os quatro tipos de operacao com IDs de 1 a 4.', 1;

    IF OBJECT_ID('tempdb..#Numeros') IS NOT NULL DROP TABLE #Numeros;

    ;WITH Digitos(n) AS
    (
        SELECT v.n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS v(n)
    ),
    Sequencia AS
    (
        SELECT ROW_NUMBER() OVER (ORDER BY a.n, b.n, c.n, d.n) AS n
        FROM Digitos AS a
        CROSS JOIN Digitos AS b
        CROSS JOIN Digitos AS c
        CROSS JOIN Digitos AS d
    )
    SELECT CONVERT(INT, n) AS n
    INTO #Numeros
    FROM Sequencia
    WHERE n <= 10000;

    CREATE UNIQUE CLUSTERED INDEX IX_Numeros_n ON #Numeros(n);

    DECLARE @Atuais INT;
    DECLARE @Lote INT;
    DECLARE @ClientesTotal INT;

    /* Clientes: completa ate @TotalClientes. */
    SELECT @Atuais = COUNT(*) FROM dbo.tbl_clientes;

    WHILE @Atuais < @TotalClientes
    BEGIN
        SET @Lote = CASE WHEN (@TotalClientes - @Atuais) > 10000 THEN 10000 ELSE (@TotalClientes - @Atuais) END;

        INSERT INTO dbo.tbl_clientes
            (cpf, nome, email, score_credito, status_conta, id_agencia)
        SELECT
            CONCAT('2', RIGHT(REPLICATE('0', 10) + CONVERT(VARCHAR(10), @Atuais + n.n), 10)),
            CASE WHEN (@Atuais + n.n) % 10 = 0
                 THEN CONCAT(N'Cliente Silva ', RIGHT('000000' + CONVERT(VARCHAR(6), @Atuais + n.n), 6))
                 ELSE CONCAT(N'Cliente ', RIGHT('000000' + CONVERT(VARCHAR(6), @Atuais + n.n), 6)) END,
            CONCAT('cliente', @Atuais + n.n, '@exemplo.test'),
            500 + ((@Atuais + n.n) % 501),
            N'Ativa',
            @AgenciaId
        FROM #Numeros AS n
        WHERE n.n <= @Lote;

        SET @Atuais += @Lote;
    END;

    /* Mapa de clientes para distribuir as transacoes de maneira deterministica. */
    IF OBJECT_ID('tempdb..#MapaClientes') IS NOT NULL DROP TABLE #MapaClientes;
    SELECT id, CONVERT(INT, ROW_NUMBER() OVER (ORDER BY id)) AS pos
    INTO #MapaClientes
    FROM dbo.tbl_clientes;
    CREATE UNIQUE CLUSTERED INDEX IX_MapaClientes_pos ON #MapaClientes(pos);
    SELECT @ClientesTotal = COUNT(*) FROM #MapaClientes;

    /* Transacoes: completa ate @TotalTransacoes. */
    SELECT @Atuais = COUNT(*) FROM dbo.tbl_transacoes;

    WHILE @Atuais < @TotalTransacoes
    BEGIN
        SET @Lote = CASE WHEN (@TotalTransacoes - @Atuais) > 10000 THEN 10000 ELSE (@TotalTransacoes - @Atuais) END;

        INSERT INTO dbo.tbl_transacoes
            (id_cliente, id_tipo, valor, taxa_aplicada, data_hora, status_auditoria)
        SELECT
            mc.id,
            x.id_tipo,
            x.valor,
            ROUND(x.valor + (x.valor * (tb.taxa_base + 4.00) / 100.00), 2),
            DATEADD(DAY, ((@Atuais + n.n) % 1800), CONVERT(DATETIME2(0), '2021-01-01T08:00:00')),
            N'Normal'
        FROM #Numeros AS n
        CROSS APPLY
        (
            SELECT
                ((@Atuais + n.n - 1) % 4) + 1 AS id_tipo,
                CONVERT(DECIMAL(15,2), 100.00 + ((@Atuais + n.n) % 14900)) AS valor
        ) AS x
        CROSS APPLY
        (
            SELECT CASE x.id_tipo
                WHEN 1 THEN CONVERT(DECIMAL(5,2), 0.50)
                WHEN 2 THEN CONVERT(DECIMAL(5,2), 1.00)
                WHEN 3 THEN CONVERT(DECIMAL(5,2), 2.00)
                ELSE CONVERT(DECIMAL(5,2), 1.50)
            END AS taxa_base
        ) AS tb
        INNER JOIN #MapaClientes AS mc
            ON mc.pos = ((@Atuais + n.n - 1) % @ClientesTotal) + 1
        WHERE n.n <= @Lote;

        SET @Atuais += @Lote;
    END;

    DROP TABLE #MapaClientes;
    DROP TABLE #Numeros;

    SELECT
        (SELECT COUNT(*) FROM dbo.tbl_clientes) AS total_clientes,
        (SELECT COUNT(*) FROM dbo.tbl_transacoes) AS total_transacoes;
END;
GO

/* 4. Verificacao do estado inicial. */
SELECT COUNT(*) AS total_agencias FROM dbo.tbl_agencias;
SELECT COUNT(*) AS total_tipos FROM dbo.tbl_tipos_operacao;
SELECT COUNT(*) AS total_clientes FROM dbo.tbl_clientes;
SELECT COUNT(*) AS total_transacoes FROM dbo.tbl_transacoes;
GO

/* 5. Execute UMA chamada por vez:
   Cenario pequeno:
   EXEC dbo.sp_gerar_base_financetec @TotalClientes=100, @TotalTransacoes=500;

   Cenario massivo RM 23211 (apos medir o pequeno):
   EXEC dbo.sp_gerar_base_financetec @TotalClientes=325000, @TotalTransacoes=325000;
*/
