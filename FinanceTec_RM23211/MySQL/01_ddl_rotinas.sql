-- =====================================================================
-- FINANCETEC - BANCO DE DADOS II
-- RM: 23211 | MySQL 8.0.16+
-- D1 = 2 (par): limite de risco = R$ 15.000,00
-- D2 = 1: taxa administrativa = (1 + 3)% = 4%
-- D3 = 1: base massiva = 300.000 + (1 x 25.000) = 325.000 registros
-- =====================================================================

SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS db_financetec_23211
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE db_financetec_23211;

-- Permite recriar os objetos programáveis sem apagar os dados das tabelas.
DROP VIEW IF EXISTS vw_operacoes_validas;
DROP TRIGGER IF EXISTS trg_validar_transacao;
DROP FUNCTION IF EXISTS fn_calcular_custo_operacao;

-- ---------------------------------------------------------------------
-- 1. TABELA DE AGENCIAS
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tbl_agencias (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo_agencia VARCHAR(10) NOT NULL,
    cidade VARCHAR(100) NOT NULL,
    uf CHAR(2) NOT NULL,
    CONSTRAINT pk_tbl_agencias PRIMARY KEY (id),
    CONSTRAINT uq_tbl_agencias_codigo UNIQUE (codigo_agencia),
    CONSTRAINT chk_tbl_agencias_uf CHECK (CHAR_LENGTH(uf) = 2)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. TABELA DE CLIENTES
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tbl_clientes (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    cpf VARCHAR(14) NOT NULL,
    nome VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL,
    score_credito SMALLINT UNSIGNED NOT NULL,
    status_conta ENUM('Ativa', 'Bloqueada') NOT NULL DEFAULT 'Ativa',
    id_agencia INT UNSIGNED NOT NULL,
    CONSTRAINT pk_tbl_clientes PRIMARY KEY (id),
    CONSTRAINT uq_tbl_clientes_cpf UNIQUE (cpf),
    CONSTRAINT chk_tbl_clientes_score CHECK (score_credito BETWEEN 0 AND 1000),
    CONSTRAINT fk_cliente_agencia FOREIGN KEY (id_agencia)
        REFERENCES tbl_agencias(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. TABELA DE TIPOS DE OPERACAO
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tbl_tipos_operacao (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    descricao ENUM('PIX', 'TED', 'Empréstimo', 'Cartão') NOT NULL,
    taxa_base DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_tbl_tipos_operacao PRIMARY KEY (id),
    CONSTRAINT chk_tbl_tipos_taxa CHECK (taxa_base >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. TABELA DE TRANSACOES
-- taxa_aplicada armazena o valor final calculado pela Stored Function,
-- conforme o enunciado pede que ela retorne o valor final da operacao.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tbl_transacoes (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_cliente INT UNSIGNED NOT NULL,
    id_tipo INT UNSIGNED NOT NULL,
    valor DECIMAL(15,2) NOT NULL,
    taxa_aplicada DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    data_hora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status_auditoria ENUM('Normal', 'Suspeita', 'Bloqueada') NOT NULL DEFAULT 'Normal',
    CONSTRAINT pk_tbl_transacoes PRIMARY KEY (id),
    CONSTRAINT chk_tbl_transacoes_valor CHECK (valor > 0),
    CONSTRAINT fk_transacao_cliente FOREIGN KEY (id_cliente)
        REFERENCES tbl_clientes(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_transacao_tipo FOREIGN KEY (id_tipo)
        REFERENCES tbl_tipos_operacao(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. TABELA DE LOG DE FRAUDES
-- O registro do bloqueio feito pela aplicacao PHP sera gravado aqui.
-- A Trigger que usa SIGNAL cancela a insercao da transacao; por isso,
-- a tentativa deve ser registrada pelo PHP no bloco catch, fora dela.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tbl_log_fraudes (
    id_log INT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_cliente INT UNSIGNED NOT NULL,
    valor_tentado DECIMAL(15,2) NOT NULL,
    motivo VARCHAR(255) NOT NULL,
    data_tentativa DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    usuario_mysql VARCHAR(288) NOT NULL,
    CONSTRAINT pk_tbl_log_fraudes PRIMARY KEY (id_log),
    CONSTRAINT fk_log_cliente FOREIGN KEY (id_cliente)
        REFERENCES tbl_clientes(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT chk_log_valor CHECK (valor_tentado > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. STORED FUNCTION
-- RM 23211: D2 = 1 -> taxa administrativa de 4%.
-- A taxa total e p_taxa_base + 4 pontos percentuais.
-- O retorno e o valor da operacao acrescido da taxa total.
-- ---------------------------------------------------------------------
DELIMITER $$

CREATE FUNCTION fn_calcular_custo_operacao(
    p_valor DECIMAL(15,2),
    p_taxa_base DECIMAL(5,2)
)
RETURNS DECIMAL(15,2)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_percentual_total DECIMAL(7,2);
    DECLARE v_valor_final DECIMAL(15,2);

    SET v_percentual_total = p_taxa_base + 4.00;
    SET v_valor_final = p_valor + (p_valor * v_percentual_total / 100.00);

    RETURN ROUND(v_valor_final, 2);
END$$

-- ---------------------------------------------------------------------
-- 7. TRIGGER BEFORE INSERT
-- Bloqueia valor acima de R$ 15.000,00 ou cliente com conta bloqueada.
-- Em operacoes permitidas, calcula automaticamente taxa_aplicada.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_validar_transacao
BEFORE INSERT ON tbl_transacoes
FOR EACH ROW
BEGIN
    DECLARE v_cliente_qtd INT DEFAULT 0;
    DECLARE v_status_conta VARCHAR(10) DEFAULT NULL;
    DECLARE v_tipo_qtd INT DEFAULT 0;
    DECLARE v_taxa_base DECIMAL(5,2) DEFAULT NULL;

    SELECT COUNT(*), MAX(status_conta)
      INTO v_cliente_qtd, v_status_conta
      FROM tbl_clientes
     WHERE id = NEW.id_cliente;

    IF v_cliente_qtd = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transacao bloqueada: cliente informado nao existe.';
    END IF;

    IF NEW.valor > 15000.00 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transacao bloqueada: limite individual de R$ 15.000,00 excedido.';
    END IF;

    IF v_status_conta = 'Bloqueada' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transacao bloqueada: a conta do cliente esta bloqueada.';
    END IF;

    SELECT COUNT(*), MAX(taxa_base)
      INTO v_tipo_qtd, v_taxa_base
      FROM tbl_tipos_operacao
     WHERE id = NEW.id_tipo;

    IF v_tipo_qtd = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transacao bloqueada: tipo de operacao inexistente.';
    END IF;

    SET NEW.taxa_aplicada = fn_calcular_custo_operacao(NEW.valor, v_taxa_base);
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- 8. VIEW CONTROLADA
-- A view mostra somente transacoes de clientes ativos e auditoria Normal.
-- Ela seleciona apenas colunas da tabela de transacoes, mantendo a relacao
-- de atualizacao em uma unica tabela; o INNER JOIN filtra clientes ativos.
-- WITH CASCADED CHECK OPTION impede que uma alteracao torne a linha invisivel.
-- ---------------------------------------------------------------------
CREATE OR REPLACE ALGORITHM = MERGE VIEW vw_operacoes_validas AS
SELECT
    t.id,
    t.id_cliente,
    t.id_tipo,
    t.valor,
    t.taxa_aplicada,
    t.data_hora,
    t.status_auditoria
FROM tbl_transacoes AS t
INNER JOIN tbl_clientes AS c
        ON c.id = t.id_cliente
WHERE c.status_conta = 'Ativa'
  AND t.status_auditoria = 'Normal'
WITH CASCADED CHECK OPTION;

-- Verificacao dos objetos criados.
SHOW TABLES;
SHOW FUNCTION STATUS WHERE Db = 'db_financetec_23211';
SHOW TRIGGERS FROM db_financetec_23211;
SHOW FULL TABLES WHERE Table_type = 'VIEW';
