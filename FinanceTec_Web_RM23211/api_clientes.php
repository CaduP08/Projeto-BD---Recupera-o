<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

$query = trim((string) ($_GET['q'] ?? ''));
if (strlen($query) < 2) {
    http_response_code(400);
    echo json_encode(['error' => 'Digite pelo menos duas letras.'], JSON_UNESCAPED_UNICODE);
    exit;
}

try {
    $conn = db();
    $pattern = '%' . $query . '%';
    $statement = $conn->prepare(
        'SELECT id, nome, status_conta FROM tbl_clientes WHERE nome LIKE ? ORDER BY nome LIMIT 50'
    );
    $statement->bind_param('s', $pattern);
    $statement->execute();
    $result = $statement->get_result();
    echo json_encode($result->fetch_all(MYSQLI_ASSOC), JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE);
    $statement->close();
} catch (Throwable $exception) {
    error_log('FinanceTec client lookup: ' . $exception->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Não foi possível consultar os clientes.'], JSON_UNESCAPED_UNICODE);
}
