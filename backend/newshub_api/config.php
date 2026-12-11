<?php
// Sesuaikan dengan MySQL Community Server pada komputer Anda.
const DB_HOST = '127.0.0.1';
const DB_PORT = '3306';
const DB_NAME = 'newshub_rbac';
const DB_USER = 'newshub_app';
const DB_PASS = 'NewsHubLab_2026!'; // Kredensial latihan lokal saja.
function db(): PDO {
static $pdo = null;
if ($pdo === null) {
$pdo = new PDO('mysql:host='.DB_HOST.';port='.DB_PORT.';dbname='.DB_NAME.';charset=utf8mb4', DB_USER, DB_PASS, [
PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
PDO::ATTR_EMULATE_PREPARES => false,
]);
}
return $pdo;
}
