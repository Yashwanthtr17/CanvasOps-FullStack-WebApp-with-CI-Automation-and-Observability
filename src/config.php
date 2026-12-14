<?php
declare(strict_types=1);

/**
 * Build a PostgreSQL connection from environment variables.
 *
 * Docker Compose and Railway provide these values. The defaults keep local
 * development working when only DB_PASSWORD is supplied in .env.
 */
function getDb(): PDO
{
    $host = getenv('DB_HOST') ?: 'db';
    $port = getenv('DB_PORT') ?: '5432';
    $database = getenv('DB_NAME') ?: 'paintings_hall-db';
    $user = getenv('DB_USER') ?: 'yashu';
    $password = getenv('DB_PASSWORD') ?: '';
    $sslMode = getenv('DB_SSLMODE') ?: 'prefer';

    $dsn = sprintf(
        'pgsql:host=%s;port=%s;dbname=%s;sslmode=%s;connect_timeout=5',
        $host,
        $port,
        $database,
        $sslMode
    );

    return new PDO($dsn, $user, $password, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
}
