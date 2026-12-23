<?php
// Skrip migrasi non-destruktif untuk memperbarui database newshub_rbac lama tanpa menghapus data.
// Jalankan lewat terminal: php backend/migrate.php [root_user] [root_password]
$adminUser = $argv[1] ?? 'root';
$adminPass = $argv[2] ?? '';

$pdo = new PDO('mysql:host=127.0.0.1;port=3306;dbname=newshub_rbac;charset=utf8mb4', $adminUser, $adminPass, [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
]);

function hasCol(PDO $pdo, string $table, string $col): bool {
    $s = $pdo->prepare('SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?');
    $s->execute([$table, $col]);
    return (bool)$s->fetchColumn();
}

// 1. Kolom tambahan pada tabel articles
if (!hasCol($pdo, 'articles', 'status')) {
    $pdo->exec("ALTER TABLE articles ADD COLUMN status ENUM('published','draft') NOT NULL DEFAULT 'published' AFTER image_url");
}
if (!hasCol($pdo, 'articles', 'is_headline')) {
    $pdo->exec("ALTER TABLE articles ADD COLUMN is_headline TINYINT(1) NOT NULL DEFAULT 0 AFTER status");
}
if (!hasCol($pdo, 'articles', 'views')) {
    $pdo->exec("ALTER TABLE articles ADD COLUMN views INT UNSIGNED NOT NULL DEFAULT 0 AFTER is_headline");
}

// 2. Tabel multi-gambar (slideshow)
$pdo->exec("CREATE TABLE IF NOT EXISTS article_images (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  article_id INT UNSIGNED NOT NULL,
  image_url VARCHAR(500) NOT NULL,
  sort_order INT UNSIGNED NOT NULL DEFAULT 0,
  FOREIGN KEY(article_id) REFERENCES articles(id) ON DELETE CASCADE
) ENGINE=InnoDB");

// Sinkronisasi image_url lama ke article_images jika belum ada
$pdo->exec("INSERT INTO article_images(article_id, image_url, sort_order)
SELECT a.id, a.image_url, 0 FROM articles a
WHERE a.image_url IS NOT NULL AND a.image_url <> ''
AND NOT EXISTS (SELECT 1 FROM article_images ai WHERE ai.article_id = a.id)");

// Tambahkan gambar slideshow contoh untuk berita AI jika baru punya <= 1 gambar
$aiId = $pdo->query("SELECT id FROM articles WHERE title='AI dan masa depan pembelajaran' LIMIT 1")->fetchColumn();
if ($aiId) {
    $cnt = (int)$pdo->query("SELECT COUNT(*) FROM article_images WHERE article_id=".(int)$aiId)->fetchColumn();
    if ($cnt <= 1) {
        $stmt = $pdo->prepare("INSERT INTO article_images(article_id, image_url, sort_order) VALUES (?, ?, ?)");
        if ($cnt === 0) {
            $stmt->execute([$aiId, 'https://images.unsplash.com/photo-1518770660439-4636190af475?w=900', 0]);
        }
        $stmt->execute([$aiId, 'https://images.unsplash.com/photo-1485827404703-89b55fcc595e?w=900', 1]);
        $stmt->execute([$aiId, 'https://images.unsplash.com/photo-1531482615713-2afd69097998?w=900', 2]);
    }
    $hasHeadline = (int)$pdo->query("SELECT COUNT(*) FROM articles WHERE is_headline=1")->fetchColumn();
    if ($hasHeadline === 0) {
        $pdo->exec("UPDATE articles SET is_headline=1 WHERE id=".(int)$aiId);
    }
}

// 3. Kolom tambahan pada tabel comments (balas komentar & moderasi otomatis)
if (!hasCol($pdo, 'comments', 'parent_id')) {
    $pdo->exec("ALTER TABLE comments ADD COLUMN parent_id INT UNSIGNED NULL DEFAULT NULL AFTER article_id,
                ADD CONSTRAINT fk_comments_parent FOREIGN KEY (parent_id) REFERENCES comments(id) ON DELETE CASCADE");
}
if (!hasCol($pdo, 'comments', 'status')) {
    $pdo->exec("ALTER TABLE comments ADD COLUMN status ENUM('approved','pending','flagged') NOT NULL DEFAULT 'approved' AFTER comment");
}
if (!hasCol($pdo, 'comments', 'flag_reason')) {
    $pdo->exec("ALTER TABLE comments ADD COLUMN flag_reason VARCHAR(190) NULL DEFAULT NULL AFTER status");
}
if (!hasCol($pdo, 'comments', 'report_count')) {
    $pdo->exec("ALTER TABLE comments ADD COLUMN report_count INT UNSIGNED NOT NULL DEFAULT 0 AFTER flag_reason");
}

// 4. Tabel laporan komentar (report)
$pdo->exec("CREATE TABLE IF NOT EXISTS comment_reports (
  user_id INT UNSIGNED NOT NULL,
  comment_id INT UNSIGNED NOT NULL,
  reason VARCHAR(190) NOT NULL DEFAULT 'Konten tidak pantas',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY(user_id, comment_id),
  FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY(comment_id) REFERENCES comments(id) ON DELETE CASCADE
) ENGINE=InnoDB");

// Pastikan user aplikasi memiliki akses penuh DML ke seluruh tabel baru
$pdo->exec("GRANT SELECT,INSERT,UPDATE,DELETE ON newshub_rbac.* TO 'newshub_app'@'localhost'");
$pdo->exec("GRANT SELECT,INSERT,UPDATE,DELETE ON newshub_rbac.* TO 'newshub_app'@'127.0.0.1'");

echo "Migrasi newshub_rbac selesai dengan sukses.\n";
