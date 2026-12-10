<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';
require_once __DIR__ . '/includes/layout.php';

$conn = null;
$connectionError = null;
try {
    $conn = db();
} catch (mysqli_sql_exception $exception) {
    $connectionError = $exception->getMessage();
}

page_header('Painel inicial', 'index.php');
if (!$conn) {
    database_help();
} else {
    $counts = [
        'Clientes' => 'tbl_clientes',
        'Transações' => 'tbl_transacoes',
        'Tentativas bloqueadas' => 'tbl_log_fraudes',
    ];
    ?>
    <section class="hero panel">
        <div>
            <p class="eyebrow">Ambiente conectado</p>
            <h2>Operações financeiras sob controle.</h2>
            <p>Terminal de transações, relatórios de auditoria e monitoramento de consultas em uma única aplicação.</p>
            <div class="hero-actions">
                <a class="button button-primary" href="nova_transacao.php">Registrar transação</a>
                <a class="button button-light" href="auditoria.php">Abrir auditoria</a>
            </div>
        </div>
        <div class="hero-symbol" aria-hidden="true">FT</div>
    </section>

    <section class="stats-grid">
        <?php foreach ($counts as $label => $table): ?>
            <?php
            $count = 0;
            try {
                $result = $conn->query('SELECT COUNT(*) AS total FROM ' . $table);
                $count = (int) $result->fetch_assoc()['total'];
            } catch (mysqli_sql_exception $exception) {
                $count = -1;
            }
            ?>
            <article class="stat-card">
                <span><?= e($label) ?></span>
                <strong><?= $count >= 0 ? number_format($count, 0, ',', '.') : '—' ?></strong>
            </article>
        <?php endforeach; ?>
    </section>

    <section class="module-grid">
        <a class="module-card" href="nova_transacao.php">
            <span class="module-number">01</span><h3>Terminal de transações</h3>
            <p>Selecione um cliente e uma operação. O trigger do MySQL valida o limite e o status da conta.</p>
            <span class="text-link">Abrir terminal →</span>
        </a>
        <a class="module-card" href="auditoria.php">
            <span class="module-number">02</span><h3>Auditoria e relatórios</h3>
            <p>Consulte Q2, Q4 e Q6, a view de operações válidas e o histórico de bloqueios.</p>
            <span class="text-link">Ver relatórios →</span>
        </a>
        <a class="module-card" href="benchmark_web.php">
            <span class="module-number">03</span><h3>Monitor de performance</h3>
            <p>Pesquise clientes na base e meça o tempo de retorno da consulta com microtime(true).</p>
            <span class="text-link">Medir consulta →</span>
        </a>
    </section>
    <p class="subtle-note">Regras deste RM: limite de R$ 15.000,00 · taxa administrativa de 4% · base massiva prevista de 325.000 clientes e 325.000 transações.</p>
    <?php
}
page_footer();
