<?php
declare(strict_types=1);

if (session_status() !== PHP_SESSION_ACTIVE) {
    session_start();
}

date_default_timezone_set('America/Sao_Paulo');

mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

/** Retorna uma conexão MySQLi compartilhada durante a requisição. */
function db(): mysqli
{
    static $connection = null;
    if ($connection instanceof mysqli) {
        return $connection;
    }

    $config = require __DIR__ . '/config.php';
    $connection = new mysqli(
        (string) $config['host'],
        (string) $config['username'],
        (string) $config['password'],
        (string) $config['database'],
        (int) $config['port']
    );
    $connection->set_charset((string) ($config['charset'] ?? 'utf8mb4'));

    return $connection;
}

/** Escapa texto antes de inseri-lo no HTML. */
function e(mixed $value): string
{
    return htmlspecialchars((string) ($value ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

/** Token CSRF usado nos formulários que alteram dados. */
function csrf_token(): string
{
    if (empty($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }
    return (string) $_SESSION['csrf_token'];
}

function csrf_is_valid(mixed $submitted): bool
{
    return is_string($submitted)
        && isset($_SESSION['csrf_token'])
        && hash_equals((string) $_SESSION['csrf_token'], $submitted);
}

/** Obtém SQLSTATE da exceção MySQLi, quando disponível. */
function mysql_sqlstate(mysqli_sql_exception $exception, ?mysqli $connection = null): string
{
    if (method_exists($exception, 'getSqlState')) {
        $state = $exception->getSqlState();
        if (is_string($state) && $state !== '') {
            return $state;
        }
    }

    // Compatibilidade com versões em que o SQLSTATE é consultado pela conexão.
    if ($connection instanceof mysqli && isset($connection->sqlstate)) {
        return (string) $connection->sqlstate;
    }

    $code = (string) $exception->getCode();
    return preg_match('/^[0-9A-Z]{5}$/', $code) ? $code : '';
}

function format_brl(mixed $value): string
{
    return 'R$ ' . number_format((float) $value, 2, ',', '.');
}

/** Renderiza uma tabela HTML a partir de linhas associativas. */
function render_table(array $rows, array $columns, string $emptyMessage = 'Nenhum registro encontrado.'): void
{
    if ($rows === []) {
        echo '<div class="empty-state">' . e($emptyMessage) . '</div>';
        return;
    }

    echo '<div class="table-wrap"><table><thead><tr>';
    foreach ($columns as $column) {
        echo '<th>' . e($column['label']) . '</th>';
    }
    echo '</tr></thead><tbody>';

    foreach ($rows as $row) {
        echo '<tr>';
        foreach ($columns as $column) {
            $value = $row[$column['key']] ?? '';
            if (isset($column['format']) && is_callable($column['format'])) {
                $value = ($column['format'])($value, $row);
            }
            echo '<td>' . e($value) . '</td>';
        }
        echo '</tr>';
    }

    echo '</tbody></table></div>';
}
