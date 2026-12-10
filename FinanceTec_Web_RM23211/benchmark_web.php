<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';
require_once __DIR__ . '/includes/layout.php';

$conn = null;
$connectionError = null;
$search = trim((string) ($_GET['q'] ?? ''));
$sampleRows = [];
$totalRows = 0;
$elapsedMs = null;
$benchmarkError = null;

try {
    $conn = db();
} catch (mysqli_sql_exception $exception) {
    $connectionError = $exception->getMessage();
}

if ($conn && $search !== '') {
    if (strlen($search) < 2) {
        $benchmarkError = 'Digite pelo menos duas letras para iniciar a pesquisa.';
    } elseif (strlen($search) > 100) {
        $benchmarkError = 'O termo de busca deve ter no máximo 100 caracteres.';
    } else {
        try {
            // Mede preparação, execução, transferência e leitura de todas as linhas retornadas.
            // A tabela HTML exibe uma amostra de até 100 linhas para não sobrecarregar a página.
            $start = microtime(true);
            $pattern = '%' . $search . '%';
            $statement = $conn->prepare(
                'SELECT id, nome, email, status_conta, score_credito
                 FROM tbl_clientes
                 WHERE nome LIKE ?'
            );
            $statement->bind_param('s', $pattern);
            $statement->execute();
            $statement->bind_result($clientPk, $clientName, $clientEmail, $clientStatus, $clientScore);

            // Fetch linha a linha para não armazenar os 325 mil resultados em memória.
            while ($statement->fetch()) {
                $totalRows++;
                if (count($sampleRows) < 100) {
                    $sampleRows[] = [
                        'id' => $clientPk,
                        'nome' => $clientName,
                        'email' => $clientEmail,
                        'status_conta' => $clientStatus,
                        'score_credito' => $clientScore,
                    ];
                }
            }
            $statement->close();
            $elapsedMs = (microtime(true) - $start) * 1000;
        } catch (mysqli_sql_exception $exception) {
            error_log('FinanceTec web benchmark: ' . $exception->getMessage());
            $benchmarkError = 'Não foi possível executar a busca. Confirme se tbl_clientes e suas colunas estão disponíveis.';
        }
    }
}

page_header('Monitor de performance web', 'benchmark_web.php');
if (!$conn) {
    database_help();
} else {
    ?>
    <section class="panel report-intro">
        <p class="eyebrow">Módulo 3</p>
        <h2>Tempo de resposta da busca de clientes</h2>
        <p>Pesquise por parte do nome na tabela <code>tbl_clientes</code>. A consulta usa <code>LIKE '%termo%'</code>, permitindo observar o custo da busca textual parcial na base de 325.000 clientes.</p>
        <form method="get" action="benchmark_web.php" class="search-form">
            <div class="search-field">
                <label for="q">Nome do cliente</label>
                <input type="search" name="q" id="q" minlength="2" maxlength="100" placeholder="Ex.: Silva" value="<?= e($search) ?>" required>
            </div>
            <button class="button button-primary" type="submit">Executar busca e medir</button>
        </form>
    </section>

    <?php if ($benchmarkError): notice('danger', $benchmarkError); endif; ?>

    <?php if ($elapsedMs !== null): ?>
        <section class="benchmark-result">
            <div class="benchmark-metric">
                <span>Tempo medido com microtime(true)</span>
                <strong><?= number_format($elapsedMs, 3, ',', '.') ?> <small>ms</small></strong>
                <span>Termo pesquisado: “<?= e($search) ?>”</span>
            </div>
            <div class="benchmark-metric secondary-metric">
                <span>Registros encontrados</span>
                <strong><?= number_format($totalRows, 0, ',', '.') ?></strong>
                <span><?= min($totalRows, 100) ?> linhas exibidas nesta tela</span>
            </div>
        </section>

        <section class="panel report-panel">
            <div class="section-heading"><div><p class="eyebrow">Resultado da consulta</p><h2>Amostra dos clientes encontrados</h2></div><span class="count-pill">Máximo 100 linhas</span></div>
            <?php render_table($sampleRows, [
                ['key'=>'id','label'=>'ID'],
                ['key'=>'nome','label'=>'Nome'],
                ['key'=>'email','label'=>'E-mail'],
                ['key'=>'status_conta','label'=>'Status da conta'],
                ['key'=>'score_credito','label'=>'Score'],
            ], 'A consulta foi executada, mas nenhum cliente corresponde ao termo informado.'); ?>
        </section>
    <?php else: ?>
        <section class="panel info-panel">
            <p class="eyebrow">Como funciona a medição</p>
            <ol class="steps-list">
                <li>O PHP registra o instante inicial com <code>microtime(true)</code>.</li>
                <li>O MySQL executa a busca parcial pelo nome do cliente.</li>
                <li>O PHP lê todas as linhas retornadas e registra o instante final.</li>
                <li>A diferença é convertida para milissegundos e exibida na tela.</li>
            </ol>
            <p class="subtle-note">O tempo medido é o tempo total da chamada entre PHP e MySQL, incluindo execução, transferência dos resultados e leitura pelo PHP. Não é uma medição isolada do relógio interno do servidor SQL.</p>
        </section>
    <?php endif; ?>
    <?php
}
page_footer();
