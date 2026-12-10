<?php
declare(strict_types=1);

/**
 * Configuração da FinanceTec - RM 23211.
 * Copie config.local.example.php para config.local.php e ajuste seu ambiente.
 * Variáveis de ambiente DB_HOST, DB_PORT, DB_NAME, DB_USER e DB_PASS também são aceitas.
 */
$defaults = [
    'host' => getenv('DB_HOST') ?: '127.0.0.1',
    'port' => (int) (getenv('DB_PORT') ?: 3306),
    'database' => getenv('DB_NAME') ?: 'db_financetec_23211',
    'username' => getenv('DB_USER') ?: 'root',
    'password' => getenv('DB_PASS') !== false ? (string) getenv('DB_PASS') : '',
    'charset' => 'utf8mb4',
];

$localFile = __DIR__ . '/config.local.php';
$local = is_file($localFile) ? require $localFile : [];

return array_merge($defaults, is_array($local) ? $local : []);
