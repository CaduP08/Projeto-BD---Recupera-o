<?php
function page_header(string $title, string $active = ''): void
{
    $nav = [
        'index.php' => 'Início',
        'nova_transacao.php' => 'Nova transação',
        'auditoria.php' => 'Auditoria',
        'benchmark_web.php' => 'Benchmark web',
    ];
    ?>
    <!doctype html>
    <html lang="pt-BR">
    <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="description" content="Sistema acadêmico FinanceTec - RM 23211">
        <title><?= e($title) ?> | FinanceTec</title>
        <link rel="stylesheet" href="assets/style.css">
    </head>
    <body>
    <header class="topbar">
        <div class="topbar-inner">
            <a class="brand" href="index.php" aria-label="FinanceTec - início">
                <span class="brand-mark">F</span>
                <span><strong>FinanceTec</strong><small>Crédito e auditoria</small></span>
            </a>
            <nav class="main-nav" aria-label="Navegação principal">
                <?php foreach ($nav as $href => $label): ?>
                    <a href="<?= e($href) ?>" class="<?= $active === $href ? 'active' : '' ?>"><?= e($label) ?></a>
                <?php endforeach; ?>
            </nav>
        </div>
    </header>
    <main class="container">
        <div class="page-heading">
            <div>
                <p class="eyebrow">Projeto de Banco de Dados II · RM 23211</p>
                <h1><?= e($title) ?></h1>
            </div>
            <div class="rule-chip"><span>Limite individual</span><strong>R$ 15.000,00</strong></div>
        </div>
    <?php
}

function page_footer(): void
{
    ?>
        <footer class="footer">
            <span>FinanceTec · Projeto acadêmico</span>
            <span>Banco: <code>db_financetec_23211</code></span>
        </footer>
    </main>
    </body>
    </html>
    <?php
}

function notice(string $type, string $message): void
{
    $class = $type === 'success' ? 'notice-success' : ($type === 'danger' ? 'notice-danger' : 'notice-info');
    echo '<div class="notice ' . e($class) . '" role="alert">' . e($message) . '</div>';
}

function database_help(string $message = 'Não foi possível conectar ao banco de dados.'): void
{
    echo '<section class="panel"><div class="notice notice-danger" role="alert">' . e($message) . '</div>';
    echo '<p>Confira as credenciais em <code>config.local.php</code>, confirme se o serviço MySQL está ligado e se o banco <code>db_financetec_23211</code> já foi criado.</p>';
    echo '<p>Execute primeiro os scripts da Parte 1 e, para o módulo de benchmark, a carga de dados da Parte 2.</p></section>';
}
