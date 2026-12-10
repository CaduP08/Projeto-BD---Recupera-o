-- =====================================================================
-- FINANCETEC - PROCEDURE DE GERACAO DE BASE PARA BENCHMARK
-- RM 23211: alvo individual = 325.000 clientes e 325.000 transacoes.
-- Execute depois de 01_ddl_rotinas.sql e 03_dados_exemplo.sql.
-- A procedure completa ate os totais informados; nao apaga dados existentes.
-- =====================================================================

USE db_financetec_23211;

DROP PROCEDURE IF EXISTS sp_gerar_base_financetec;

DELIMITER $$

CREATE PROCEDURE sp_gerar_base_financetec(
    IN p_total_clientes INT UNSIGNED,
    IN p_total_transacoes INT UNSIGNED
)
BEGIN
    DECLARE v_clientes_atuais INT UNSIGNED DEFAULT 0;
    DECLARE v_transacoes_atuais INT UNSIGNED DEFAULT 0;
    DECLARE v_clientes_total INT UNSIGNED DEFAULT 0;
    DECLARE v_lote INT UNSIGNED DEFAULT 0;
    DECLARE v_offset INT UNSIGNED DEFAULT 0;
    DECLARE v_agencia_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_tipos_ok INT DEFAULT 0;

    IF p_total_clientes = 0 OR p_total_transacoes = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Informe quantidades maiores que zero para clientes e transacoes.';
    END IF;

    SELECT MIN(id) INTO v_agencia_id FROM tbl_agencias;
    SELECT COUNT(*) INTO v_tipos_ok
      FROM tbl_tipos_operacao
     WHERE id IN (1, 2, 3, 4);

    IF v_agencia_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cadastre ao menos uma agencia antes de gerar a base.';
    END IF;

    IF v_tipos_ok <> 4 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cadastre os quatro tipos de operacao com IDs de 1 a 4.';
    END IF;

    -- Tabela temporaria com sequencia de 1 a 1000 para inserir em lotes.
    DROP TEMPORARY TABLE IF EXISTS tmp_seq_financetec;
    CREATE TEMPORARY TABLE tmp_seq_financetec (
        n INT UNSIGNED NOT NULL PRIMARY KEY
    ) ENGINE=MEMORY;

    INSERT INTO tmp_seq_financetec (n)
    SELECT u.n + (d.n * 10) + (c.n * 100) + 1
    FROM
        (SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) AS u
    CROSS JOIN
        (SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) AS d
    CROSS JOIN
        (SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
         UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) AS c;

    -- Completa a tabela de clientes ate o total solicitado.
    SELECT COUNT(*) INTO v_clientes_atuais FROM tbl_clientes;

    WHILE v_clientes_atuais < p_total_clientes DO
        SET v_lote = LEAST(1000, p_total_clientes - v_clientes_atuais);
        SET v_offset = v_clientes_atuais;

        INSERT INTO tbl_clientes
            (cpf, nome, email, score_credito, status_conta, id_agencia)
        SELECT
            LPAD(20000000000 + v_offset + s.n, 11, '0'),
            IF(MOD(v_offset + s.n, 10) = 0,
               CONCAT('Cliente Silva ', LPAD(v_offset + s.n, 6, '0')),
               CONCAT('Cliente ', LPAD(v_offset + s.n, 6, '0'))),
            CONCAT('cliente', v_offset + s.n, '@exemplo.test'),
            500 + MOD(v_offset + s.n, 501),
            'Ativa',
            v_agencia_id
        FROM tmp_seq_financetec AS s
        WHERE s.n <= v_lote;

        SET v_clientes_atuais = v_clientes_atuais + v_lote;
    END WHILE;

    -- Mapa ordenado de clientes para distribuir as transacoes sem depender
    -- de IDs consecutivos ou de uma subconsulta repetida a cada linha.
    DROP TEMPORARY TABLE IF EXISTS tmp_cliente_pos_financetec;
    CREATE TEMPORARY TABLE tmp_cliente_pos_financetec
    ENGINE=InnoDB
    AS
    SELECT id, ROW_NUMBER() OVER (ORDER BY id) AS pos
    FROM tbl_clientes;

    ALTER TABLE tmp_cliente_pos_financetec ADD PRIMARY KEY (pos);
    SELECT COUNT(*) INTO v_clientes_total FROM tmp_cliente_pos_financetec;

    -- Completa a tabela de transacoes ate o total solicitado.
    SELECT COUNT(*) INTO v_transacoes_atuais FROM tbl_transacoes;

    WHILE v_transacoes_atuais < p_total_transacoes DO
        SET v_lote = LEAST(1000, p_total_transacoes - v_transacoes_atuais);
        SET v_offset = v_transacoes_atuais;

        INSERT INTO tbl_transacoes
            (id_cliente, id_tipo, valor, taxa_aplicada, data_hora, status_auditoria)
        SELECT
            cp.id,
            MOD(v_offset + s.n - 1, 4) + 1,
            100.00 + MOD(v_offset + s.n, 14900),
            0.00,
            TIMESTAMPADD(DAY, MOD(v_offset + s.n, 1800), '2021-01-01 08:00:00'),
            'Normal'
        FROM tmp_seq_financetec AS s
        INNER JOIN tmp_cliente_pos_financetec AS cp
            ON cp.pos = MOD(v_offset + s.n - 1, v_clientes_total) + 1
        WHERE s.n <= v_lote;

        -- O trigger trg_validar_transacao calcula taxa_aplicada em cada linha.
        SET v_transacoes_atuais = v_transacoes_atuais + v_lote;
    END WHILE;

    DROP TEMPORARY TABLE IF EXISTS tmp_cliente_pos_financetec;
    DROP TEMPORARY TABLE IF EXISTS tmp_seq_financetec;

    SELECT
        (SELECT COUNT(*) FROM tbl_clientes) AS total_clientes,
        (SELECT COUNT(*) FROM tbl_transacoes) AS total_transacoes;
END$$

DELIMITER ;

-- CENARIO PEQUENO (solicitado no enunciado):
-- CALL sp_gerar_base_financetec(100, 500);
--
-- CENARIO MASSIVO INDIVIDUAL DO RM 23211:
-- 325.000 clientes e 325.000 transacoes (alvo em cada tabela).
-- Execute somente depois de registrar os tempos do cenario pequeno:
-- CALL sp_gerar_base_financetec(325000, 325000);
--
-- A procedure nao apaga dados. Se o total ja estiver atingido, nao insere
-- novas linhas naquela tabela. A carga pode demorar conforme o computador.
