<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

require_once __DIR__ . '/config.php';

/**
 * Send one JSON response and stop the request.
 */
function sendJson(array $payload, int $status = 200): void
{
    http_response_code($status);
    echo json_encode(
        $payload,
        JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE
    );
    exit;
}

function sendError(string $message, int $status): void
{
    sendJson(['success' => false, 'error' => $message], $status);
}

/**
 * Read the request body as a JSON object.
 * A JSON array or a malformed body is rejected with HTTP 400.
 */
function readJsonBody(): array
{
    $rawBody = file_get_contents('php://input');

    try {
        $data = json_decode((string) $rawBody, true, 512, JSON_THROW_ON_ERROR);
    } catch (JsonException $exception) {
        sendError('Invalid JSON body', 400);
    }

    if (!is_array($data)) {
        sendError('Invalid JSON body', 400);
    }

    return $data;
}

/**
 * Validate a required text field and keep it within the database column size.
 */
function requiredText(array $input, string $field, int $maxLength): string
{
    $value = $input[$field] ?? null;

    if (!is_string($value) || trim($value) === '') {
        sendError('Title and artist are required', 400);
    }

    $value = trim($value);
    $length = function_exists('mb_strlen') ? mb_strlen($value, 'UTF-8') : strlen($value);

    if ($length > $maxLength) {
        sendError(ucfirst($field) . " must be {$maxLength} characters or fewer", 400);
    }

    return $value;
}

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = getDb();

    if ($method === 'GET') {
        $statement = $pdo->query(
            'SELECT id, title, artist, year, image_url, description, created_at
             FROM paintings
             ORDER BY created_at DESC'
        );

        sendJson(['success' => true, 'data' => $statement->fetchAll()]);
    }

    if ($method === 'POST') {
        $input = readJsonBody();
        $title = requiredText($input, 'title', 255);
        $artist = requiredText($input, 'artist', 255);

        $year = $input['year'] ?? null;
        if ($year === null || $year === '') {
            $year = null;
        } else {
            $year = filter_var($year, FILTER_VALIDATE_INT, [
                'options' => ['min_range' => 0, 'max_range' => 9999],
            ]);

            if ($year === false) {
                sendError('Year must be a number between 0 and 9999', 400);
            }
        }

        $imageUrl = $input['image_url'] ?? null;
        if ($imageUrl === null || $imageUrl === '') {
            $imageUrl = null;
        } elseif (!is_string($imageUrl) || filter_var($imageUrl, FILTER_VALIDATE_URL) === false) {
            sendError('Image URL must be a valid URL', 400);
        } else {
            $scheme = strtolower((string) parse_url($imageUrl, PHP_URL_SCHEME));
            if (!in_array($scheme, ['http', 'https'], true)) {
                sendError('Image URL must start with http:// or https://', 400);
            }
        }

        $description = $input['description'] ?? null;
        if ($description === null) {
            $description = null;
        } elseif (!is_string($description)) {
            sendError('Description must be text', 400);
        } else {
            $description = trim($description);
            if ($description === '') {
                $description = null;
            }
        }

        $statement = $pdo->prepare(
            'INSERT INTO paintings (title, artist, year, image_url, description)
             VALUES (:title, :artist, :year, :image_url, :description)
             RETURNING id'
        );
        $statement->execute([
            ':title' => $title,
            ':artist' => $artist,
            ':year' => $year,
            ':image_url' => $imageUrl,
            ':description' => $description,
        ]);

        sendJson(['success' => true, 'id' => (int) $statement->fetchColumn()]);
    }

    if ($method === 'DELETE') {
        $id = filter_var($_GET['id'] ?? null, FILTER_VALIDATE_INT, [
            'options' => ['min_range' => 1],
        ]);

        if ($id === false) {
            sendError('A valid painting id is required', 400);
        }

        $statement = $pdo->prepare('DELETE FROM paintings WHERE id = :id');
        $statement->execute([':id' => $id]);

        if ($statement->rowCount() === 0) {
            sendError('Painting not found', 404);
        }

        sendJson(['success' => true, 'message' => 'Painting deleted']);
    }

    header('Allow: GET, POST, DELETE');
    sendError('Method not allowed', 405);
} catch (Throwable $exception) {
    error_log('Paintings API error: ' . $exception->getMessage());
    sendError('Internal server error', 500);
}
