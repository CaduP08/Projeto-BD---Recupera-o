<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';
require_once __DIR__ . '/includes/layout.php';

$conn = null;
$connectionError = null;
$alert = null;
$logMessage = null;
$successMessage = null;
$clientId = '';
$typeId = '';
$valueInput = '';

try {
    $conn = db();
} catch (mysqli_sql_exception $exception) {
    $connectionError = $exception->getMessage();
}

if ($conn && $_SERVER['REQUEST_METHOD'] === 'POST') {
    $clientId = (string) ($_POST['id_cliente'] ?? '');
    $typeId = (string) ($_POST['id_tipo'] ?? '');
    $valueInput = trim((string) ($_POST['valor'] ?? ''));

    if (!csrf_is_valid($_POST['csrf_token'] ?? null)) {
        $alert = ['danger', 'Sessão do formulário expirada. Atualize a página e tente novamente.'];
    } elseif (!ctype_digit($clientId) || (int) $clientId < 1 || !ctype_digit($typeId) || (int) $typeId < 1) {
        $alert = ['danger', 'Selecione um cliente e um tipo de operação válidos.'];
    } else {
        $normalizedValue = str_replace(',', '.', $valueInput);
        if (!preg_match('/^\d{1,13}(?:\.\d{1,2})?$/', $normalizedValue) || (float) $normalizedValue <= 0) {
            $alert = ['danger', 'Informe um valor monetário maior que zero, com no máximo duas casas decimais.'];
        } else {
            $amount = (float) $normalizedValue;
            try {
                // A aplicação não calcula nem simula o limite: a Trigger MySQL é a autoridade da regra.
                $statement = $conn->prepare(
                    'INSERT INTO tbl_transacoes (id_cliente, id_tipo, valor) VALUES (?, ?, ?)'
                );
                $clientIdInt = (int) $clientId;
                $typeIdInt = (int) $typeId;
                $statement->bind_param('iid', $clientIdInt, $typeIdInt, $amount);
                $statement->execute();
                $newId = $conn->insert_id;
                $statement->close();
                $successMessage = 'Transação #' . $newId . ' registrada com sucesso. A taxa final foi calculada pela Trigger e pela Stored Function do MySQL.';
                $clientId = '';
                $typeId = '';
                $valueInput = '';
            } catch (mysqli_sql_exception $exception) {
                $state = mysql_sqlstate($exception, $conn);
                if ($state === '45000') {
                    // O SIGNAL cancela a inserção. O log é gravado em uma nova instrução, fora da inserção cancelada.
                    $alert = ['danger', $exception->getMessage()];
                    try {
                        $reason = substr($exception->getMessage(), 0, 255);
                        $log = $conn->prepare(
                            'INSERT INTO tbl_log_fraudes (id_cliente, valor_tentado, motivo, usuario_mysql)
                             VALUES (?, ?, ?, CURRENT_USER())'
                        );
                        $clientIdInt = (int) $clientId;
                        $log->bind_param('ids', $clientIdInt, $amount, $reason);
                        $log->execute();
                        $log->close();
                        $logMessage = 'A tentativa bloqueada foi registrada em tbl_log_fraudes.';
                    } catch (mysqli_sql_exception $logException) {
                        $logMessage = 'A transação foi bloqueada, mas não foi possível gravar o log. Verifique a tabela tbl_log_fraudes e a conexão: ' . $logException->getMessage();
                    }
                } else {
                    error_log('FinanceTec insert error [' . $state . ']: ' . $exception->getMessage());
                    $alert = ['danger', 'Não foi possível concluir a transação por um erro no banco de dados. Verifique a estrutura e os dados cadastrados.'];
                }
            }
        }
    }
}

$clients = [];
$types = [];
if ($conn) {
    try {
        // A lista inicial é limitada para não transferir 325 mil opções ao navegador.
        // A pesquisa dinâmica abaixo permite localizar outros clientes na base massiva.
        $clientResult = $conn->query(
            "SELECT id, nome, status_conta FROM tbl_clientes ORDER BY id ASC LIMIT 1000"
        );
        $clients = $clientResult->fetch_all(MYSQLI_ASSOC);

        $typeResult = $conn->query('SELECT id, descricao FROM tbl_tipos_operacao ORDER BY id');
        $types = $typeResult->fetch_all(MYSQLI_ASSOC);
    } catch (mysqli_sql_exception $exception) {
        $connectionError = $exception->getMessage();
    }
}

page_header('Terminal de transações', 'nova_transacao.php');
if (!$conn || $connectionError) {
    database_help('Não foi possível carregar as opções do formulário. ' . ($connectionError ? 'Confira se as tabelas da Parte 1 foram criadas.' : ''));
} else {
    if ($successMessage) notice('success', $successMessage);
    if ($alert) notice($alert[0], $alert[1]);
    if ($logMessage) notice(str_starts_with($logMessage, 'A tentativa') ? 'info' : 'danger', $logMessage);
    ?>
    <section class="content-grid">
        <div class="panel form-panel">
            <div class="section-heading">
                <div><p class="eyebrow">Módulo 1</p><h2>Nova operação</h2></div>
                <span class="status-pill">Validação no MySQL</span>
            </div>
            <p class="section-intro">Preencha os dados. A Trigger <code>trg_validar_transacao</code> decide se a operação pode ser gravada e calcula o valor final.</p>
            <form method="post" action="nova_transacao.php" class="form-stack">
                <input type="hidden" name="csrf_token" value="<?= e(csrf_token()) ?>">

                <label for="client-search">Localizar cliente na base</label>
                <input type="search" id="client-search" placeholder="Digite pelo menos 2 letras do nome" autocomplete="off">
                <small class="field-help">A lista inicial contém até 1.000 clientes; a busca dinâmica consulta os demais registros.</small>

                <label for="id_cliente">Cliente</label>
                <select name="id_cliente" id="id_cliente" required>
                    <option value="">Selecione um cliente</option>
                    <?php foreach ($clients as $client): ?>
                        <option value="<?= (int) $client['id'] ?>" <?= (string) $clientId === (string) $client['id'] ? 'selected' : '' ?>>
                            #<?= (int) $client['id'] ?> · <?= e($client['nome']) ?> (<?= e($client['status_conta']) ?>)
                        </option>
                    <?php endforeach; ?>
                </select>

                <label for="id_tipo">Tipo de operação</label>
                <select name="id_tipo" id="id_tipo" required>
                    <option value="">Selecione o tipo</option>
                    <?php foreach ($types as $type): ?>
                        <option value="<?= (int) $type['id'] ?>" <?= (string) $typeId === (string) $type['id'] ? 'selected' : '' ?>><?= e($type['descricao']) ?></option>
                    <?php endforeach; ?>
                </select>

                <label for="valor">Valor da transação (R$)</label>
                <input type="number" name="valor" id="valor" min="0.01" step="0.01" inputmode="decimal" placeholder="Ex.: 2500.00" value="<?= e($valueInput) ?>" required>
                <small class="field-help">Limite individual: R$ 15.000,00. O formulário permite informar valores maiores para demonstrar a exceção disparada pelo banco.</small>

                <button class="button button-primary" type="submit">Enviar transação</button>
            </form>
        </div>
        <aside class="panel side-panel">
            <p class="eyebrow">Regras individuais</p>
            <div class="rule-value"><span>D1 · Limite de risco</span><strong>R$ 15.000,00</strong></div>
            <div class="rule-value"><span>D2 · Taxa administrativa</span><strong>4%</strong></div>
            <ul class="check-list">
                <li>Cliente deve estar com a conta ativa.</li>
                <li>Valor acima do limite gera <code>SQLSTATE 45000</code>.</li>
                <li>O erro original do MySQL é mostrado no alerta vermelho.</li>
                <li>A tentativa bloqueada é gravada no log.</li>
            </ul>
            <p class="subtle-note">A aplicação não substitui a regra do banco. A validação definitiva acontece na Trigger.</p>
        </aside>
    </section>
    <script>
    (() => {
        const search = document.getElementById('client-search');
        const select = document.getElementById('id_cliente');
        let debounceTimer = null;
        let requestNumber = 0;

        search.addEventListener('input', () => {
            const query = search.value.trim();
            if (query.length < 2) return;
            window.clearTimeout(debounceTimer);
            debounceTimer = window.setTimeout(async () => {
                const currentRequest = ++requestNumber;
                try {
                    const response = await fetch('api_clientes.php?q=' + encodeURIComponent(query), {
                        headers: { 'Accept': 'application/json' }
                    });
                    if (!response.ok) throw new Error('Falha na busca');
                    const clients = await response.json();
                    if (currentRequest !== requestNumber) return;

                    const selectedBefore = select.value;
                    select.replaceChildren(new Option('Selecione um cliente', ''));
                    for (const client of clients) {
                        const label = `#${client.id} · ${client.nome} (${client.status_conta})`;
                        const option = new Option(label, client.id);
                        if (String(client.id) === selectedBefore) option.selected = true;
                        select.add(option);
                    }
                    if (clients.length === 0) {
                        select.replaceChildren(new Option('Nenhum cliente encontrado', ''));
                    }
                } catch (error) {
                    console.error(error);
                }
            }, 250);
        });
    })();
    </script>
    <?php
}
page_footer();
