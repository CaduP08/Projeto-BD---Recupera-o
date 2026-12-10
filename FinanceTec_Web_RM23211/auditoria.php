<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';
require_once __DIR__ . '/includes/layout.php';

$conn = null;
$connectionError = null;
$q2 = $q4 = $q6 = $logs = [];
$queryErrors = [];
try {
    $conn = db();
} catch (mysqli_sql_exception $exception) {
    $connectionError = $exception->getMessage();
}

if ($conn) {
    $queries = [
        'q2' => "SELECT
                    t.id AS id_transacao,
                    c.nome AS cliente,
                    a.codigo_agencia,
                    a.cidade,
                    tp.descricao AS tipo_operacao,
                    t.valor,
                    t.data_hora,
                    t.status_auditoria
                 FROM tbl_transacoes AS t
                 INNER JOIN tbl_clientes AS c ON c.id = t.id_cliente
                 INNER JOIN tbl_agencias AS a ON a.id = c.id_agencia
                 INNER JOIN tbl_tipos_operacao AS tp ON tp.id = t.id_tipo
                 WHERE t.valor BETWEEN 500.00 AND 15000.00
                   AND tp.descricao IN ('PIX', 'TED', 'Empréstimo')
                   AND t.data_hora BETWEEN '2021-01-01 00:00:00' AND '2026-12-31 23:59:59'
                 ORDER BY t.data_hora DESC LIMIT 100",
        'q4' => "SELECT
                    a.cidade,
                    tp.descricao AS tipo_operacao,
                    COUNT(t.id) AS quantidade_operacoes,
                    SUM(t.valor) AS soma_valores,
                    AVG(t.valor) AS media_valores,
                    MAX(t.valor) AS maior_operacao
                 FROM tbl_transacoes AS t
                 INNER JOIN tbl_clientes AS c ON c.id = t.id_cliente
                 INNER JOIN tbl_agencias AS a ON a.id = c.id_agencia
                 INNER JOIN tbl_tipos_operacao AS tp ON tp.id = t.id_tipo
                 GROUP BY a.cidade, tp.descricao
                 HAVING AVG(t.valor) > 2000.00
                 ORDER BY a.cidade, media_valores DESC",
        'q6' => "SELECT
                    v.id AS id_transacao,
                    c.nome AS cliente,
                    tp.descricao AS tipo_operacao,
                    v.valor,
                    tp.taxa_base,
                    fn_calcular_custo_operacao(v.valor, tp.taxa_base) AS valor_final_calculado,
                    v.data_hora
                 FROM vw_operacoes_validas AS v
                 INNER JOIN tbl_clientes AS c ON c.id = v.id_cliente
                 INNER JOIN tbl_tipos_operacao AS tp ON tp.id = v.id_tipo
                 ORDER BY v.data_hora DESC LIMIT 100",
        'logs' => "SELECT
                    l.id_log,
                    l.id_cliente,
                    c.nome AS cliente,
                    l.valor_tentado,
                    l.motivo,
                    l.data_tentativa,
                    l.usuario_mysql
                  FROM tbl_log_fraudes AS l
                  INNER JOIN tbl_clientes AS c ON c.id = l.id_cliente
                  ORDER BY l.data_tentativa DESC, l.id_log DESC LIMIT 100",
    ];

    foreach ($queries as $key => $sql) {
        try {
            $result = $conn->query($sql);
            $$key = $result->fetch_all(MYSQLI_ASSOC);
        } catch (mysqli_sql_exception $exception) {
            $queryErrors[$key] = $exception->getMessage();
            error_log('FinanceTec ' . $key . ': ' . $exception->getMessage());
        }
    }
}

page_header('Painel de auditoria e relatórios', 'auditoria.php');
if (!$conn) {
    database_help();
} else {
    ?>
    <section class="panel report-intro">
        <p class="eyebrow">Módulo 2</p>
        <h2>Consultas analíticas e trilha de auditoria</h2>
        <p>Esta tela executa as consultas Q2, Q4 e Q6 da Parte 1 e apresenta as tentativas bloqueadas registradas pelo terminal PHP.</p>
    </section>

    <?php if (isset($queryErrors['q2']) || isset($queryErrors['q4']) || isset($queryErrors['q6']) || isset($queryErrors['logs'])): ?>
        <div class="notice notice-danger">Uma ou mais consultas não puderam ser executadas. Confirme se as tabelas, a Stored Function e a View da Parte 1 foram criadas corretamente.</div>
    <?php endif; ?>

    <section class="panel report-panel">
        <div class="section-heading"><div><p class="eyebrow">Q2 · INNER JOIN</p><h2>Operações por cliente, agência e tipo</h2></div><span class="count-pill"><?= count($q2) ?> linhas</span></div>
        <?php if (isset($queryErrors['q2'])): ?><div class="notice notice-danger">Q2: <?= e($queryErrors['q2']) ?></div><?php else: ?>
            <?php render_table($q2, [
                ['key'=>'id_transacao','label'=>'ID'],
                ['key'=>'cliente','label'=>'Cliente'],
                ['key'=>'codigo_agencia','label'=>'Agência'],
                ['key'=>'cidade','label'=>'Cidade'],
                ['key'=>'tipo_operacao','label'=>'Operação'],
                ['key'=>'valor','label'=>'Valor','format'=>fn($v) => format_brl($v)],
                ['key'=>'data_hora','label'=>'Data / hora'],
                ['key'=>'status_auditoria','label'=>'Auditoria'],
            ], 'A consulta Q2 não retornou registros.'); ?>
            <p class="table-footnote">Exibição limitada aos 100 registros mais recentes que atendem aos filtros do enunciado.</p>
        <?php endif; ?>
    </section>

    <section class="panel report-panel">
        <div class="section-heading"><div><p class="eyebrow">Q4 · GROUP BY / HAVING</p><h2>Agregação por cidade e operação</h2></div><span class="count-pill"><?= count($q4) ?> grupos</span></div>
        <?php if (isset($queryErrors['q4'])): ?><div class="notice notice-danger">Q4: <?= e($queryErrors['q4']) ?></div><?php else: ?>
            <?php render_table($q4, [
                ['key'=>'cidade','label'=>'Cidade'],
                ['key'=>'tipo_operacao','label'=>'Operação'],
                ['key'=>'quantidade_operacoes','label'=>'Quantidade'],
                ['key'=>'soma_valores','label'=>'Soma','format'=>fn($v) => format_brl($v)],
                ['key'=>'media_valores','label'=>'Média','format'=>fn($v) => format_brl($v)],
                ['key'=>'maior_operacao','label'=>'Maior operação','format'=>fn($v) => format_brl($v)],
            ], 'Nenhum grupo possui média acima de R$ 2.000,00.'); ?>
        <?php endif; ?>
    </section>

    <section class="panel report-panel">
        <div class="section-heading"><div><p class="eyebrow">Q6 · VIEW + STORED FUNCTION</p><h2>Operações válidas e custo calculado</h2></div><span class="count-pill"><?= count($q6) ?> linhas</span></div>
        <?php if (isset($queryErrors['q6'])): ?><div class="notice notice-danger">Q6: <?= e($queryErrors['q6']) ?></div><?php else: ?>
            <?php render_table($q6, [
                ['key'=>'id_transacao','label'=>'ID'],
                ['key'=>'cliente','label'=>'Cliente'],
                ['key'=>'tipo_operacao','label'=>'Operação'],
                ['key'=>'valor','label'=>'Valor original','format'=>fn($v) => format_brl($v)],
                ['key'=>'taxa_base','label'=>'Taxa base (%)','format'=>fn($v) => number_format((float)$v, 2, ',', '.') . '%'],
                ['key'=>'valor_final_calculado','label'=>'Valor final calculado','format'=>fn($v) => format_brl($v)],
                ['key'=>'data_hora','label'=>'Data / hora'],
            ], 'A View vw_operacoes_validas ainda não possui operações válidas.'); ?>
            <p class="table-footnote">O valor final é calculado pela função fn_calcular_custo_operacao usando a taxa-base e os 4% individuais do RM 23211.</p>
        <?php endif; ?>
    </section>

    <section class="panel report-panel">
        <div class="section-heading"><div><p class="eyebrow">LOG DE FRAUDES</p><h2>Tentativas bloqueadas</h2></div><span class="count-pill"><?= count($logs) ?> registros</span></div>
        <?php if (isset($queryErrors['logs'])): ?><div class="notice notice-danger">Log: <?= e($queryErrors['logs']) ?></div><?php else: ?>
            <?php render_table($logs, [
                ['key'=>'id_log','label'=>'Log'],
                ['key'=>'id_cliente','label'=>'ID cliente'],
                ['key'=>'cliente','label'=>'Cliente'],
                ['key'=>'valor_tentado','label'=>'Valor tentado','format'=>fn($v) => format_brl($v)],
                ['key'=>'motivo','label'=>'Mensagem retornada pelo banco'],
                ['key'=>'data_tentativa','label'=>'Data / hora'],
                ['key'=>'usuario_mysql','label'=>'Usuário MySQL'],
            ], 'Nenhuma tentativa bloqueada foi registrada até o momento.'); ?>
            <p class="table-footnote">A tela mostra as 100 tentativas mais recentes. A gravação é feita pelo bloco catch do terminal PHP, após o MySQL rejeitar a inserção.</p>
        <?php endif; ?>
    </section>
    <?php
}
page_footer();
