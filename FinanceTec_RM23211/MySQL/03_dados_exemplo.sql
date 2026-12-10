-- =====================================================================
-- FINANCETEC - DADOS DE EXEMPLO PARA VALIDACAO
-- RM: 23211 | Execute depois de 01_ddl_rotinas.sql.
-- CPFs e e-mails abaixo sao dados ficticios para fins didaticos.
-- =====================================================================

USE db_financetec_23211;

-- Agencias
INSERT INTO tbl_agencias (id, codigo_agencia, cidade, uf) VALUES
(1, 'AG001', 'Sao Paulo', 'SP'),
(2, 'AG002', 'Campinas', 'SP'),
(3, 'AG003', 'Santos', 'SP')
ON DUPLICATE KEY UPDATE
    codigo_agencia = VALUES(codigo_agencia),
    cidade = VALUES(cidade),
    uf = VALUES(uf);

-- Tipos de operacao e respectivas taxas-base (%).
INSERT INTO tbl_tipos_operacao (id, descricao, taxa_base) VALUES
(1, 'PIX', 0.50),
(2, 'TED', 1.00),
(3, 'Empréstimo', 2.00),
(4, 'Cartão', 1.50)
ON DUPLICATE KEY UPDATE
    descricao = VALUES(descricao),
    taxa_base = VALUES(taxa_base);

-- Clientes: o cliente Felipe sera usado para demonstrar ausencia de transacoes.
INSERT INTO tbl_clientes
    (id, cpf, nome, email, score_credito, status_conta, id_agencia)
VALUES
(1, '12345678901', 'Ana Silva', 'ana.silva@example.test', 850, 'Ativa', 1),
(2, '23456789012', 'Bruno Souza', 'bruno.souza@example.test', 720, 'Ativa', 1),
(3, '34567890123', 'Carla Lima', 'carla.lima@example.test', 920, 'Ativa', 2),
(4, '45678901234', 'Diego Santos', 'diego.santos@example.test', 430, 'Bloqueada', 2),
(5, '56789012345', 'Elisa Silva', 'elisa.silva@example.test', 670, 'Ativa', 3),
(6, '67890123456', 'Felipe Rocha', 'felipe.rocha@example.test', 790, 'Ativa', 3)
ON DUPLICATE KEY UPDATE
    cpf = VALUES(cpf),
    nome = VALUES(nome),
    email = VALUES(email),
    score_credito = VALUES(score_credito),
    status_conta = VALUES(status_conta),
    id_agencia = VALUES(id_agencia);

-- Transacoes de exemplo (todas abaixo do limite individual de R$ 15.000,00).
-- O trigger calcula taxa_aplicada automaticamente.
INSERT INTO tbl_transacoes
    (id, id_cliente, id_tipo, valor, data_hora, status_auditoria)
VALUES
(1, 1, 1, 3500.00, '2026-12-01 09:00:00', 'Normal'),
(2, 2, 1, 3000.00, '2026-12-01 10:15:00', 'Normal'),
(3, 1, 2, 4200.00, '2026-12-02 11:30:00', 'Normal'),
(4, 2, 3, 9200.00, '2026-12-03 13:45:00', 'Normal'),
(5, 3, 1, 2100.00, '2026-12-04 14:00:00', 'Normal'),
(6, 3, 2, 3800.00, '2026-12-05 15:20:00', 'Normal'),
(7, 5, 4, 2800.00, '2026-12-06 16:10:00', 'Normal')
ON DUPLICATE KEY UPDATE
    id_cliente = VALUES(id_cliente),
    id_tipo = VALUES(id_tipo),
    valor = VALUES(valor),
    data_hora = VALUES(data_hora),
    status_auditoria = VALUES(status_auditoria);

-- Conferencia dos dados de exemplo.
SELECT COUNT(*) AS total_agencias FROM tbl_agencias;
SELECT COUNT(*) AS total_clientes FROM tbl_clientes;
SELECT COUNT(*) AS total_tipos FROM tbl_tipos_operacao;
SELECT COUNT(*) AS total_transacoes FROM tbl_transacoes;
SELECT id, id_cliente, id_tipo, valor, taxa_aplicada, status_auditoria
FROM tbl_transacoes
ORDER BY id;
