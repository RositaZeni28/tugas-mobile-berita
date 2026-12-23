<?php
function reply(int $status, array $data): never {
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function input(): array {
    $b = json_decode(file_get_contents('php://input'), true);
    if (!is_array($b)) reply(400, ['message' => 'JSON tidak valid']);
    return $b;
}

function field(array $b, string $k): string {
    return is_string($b[$k] ?? null) ? trim($b[$k]) : '';
}

function query(PDO $db, string $sql, array $p = []): PDOStatement {
    $s = $db->prepare($sql);
    $s->execute($p);
    return $s;
}

function currentUser(PDO $db, bool $optional = false): ?array {
    $token = $_SERVER['HTTP_X_AUTH_TOKEN'] ?? '';
    if ($token === '' && $optional) return null;
    if (!preg_match('/^[a-f0-9]{64}$/D', $token)) reply(401, ['message' => 'Silakan login']);
    $u = query(
        $db,
        'SELECT u.id,u.name,u.email,u.role FROM users u JOIN sessions s ON s.user_id=u.id WHERE s.token_hash=? AND s.expires_at>NOW()',
        [hash('sha256', $token)]
    )->fetch();
    if (!$u) reply(401, ['message' => 'Sesi tidak valid atau berakhir']);
    return $u;
}

function requireRole(PDO $db, string $role): array {
    $u = currentUser($db);
    if ($u['role'] !== $role) reply(403, ['message' => 'Hak akses ditolak']);
    return $u;
}

function articleSelect(): string {
    return "SELECT a.*,c.name AS category,u.name AS author,
(SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='like') AS likes,
(SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='dislike') AS dislikes,
(SELECT COUNT(*) FROM comments m WHERE m.article_id=a.id AND m.status='approved') AS comment_count
FROM articles a JOIN categories c ON c.id=a.category_id JOIN users u ON u.id=a.author_id";
}

function attachImages(PDO $db, array $rows): array {
    if (!$rows) return [];
    $ids = array_map(fn($r) => (int)$r['id'], $rows);
    $placeholders = implode(',', array_fill(0, count($ids), '?'));
    $imgRows = query(
        $db,
        "SELECT article_id, image_url FROM article_images WHERE article_id IN ($placeholders) ORDER BY sort_order ASC, id ASC",
        $ids
    )->fetchAll();

    $map = [];
    foreach ($imgRows as $ir) {
        $aid = (int)$ir['article_id'];
        $map[$aid][] = $ir['image_url'];
    }

    foreach ($rows as &$r) {
        $aid = (int)$r['id'];
        $imgs = $map[$aid] ?? [];
        if (!$imgs && !empty($r['image_url'])) {
            $imgs = [$r['image_url']];
        }
        $r['images'] = $imgs;
        if (empty($r['image_url']) && $imgs) {
            $r['image_url'] = $imgs[0];
        }
        $r['is_headline'] = (bool)($r['is_headline'] ?? false);
        $r['views'] = (int)($r['views'] ?? 0);
    }
    unset($r);
    return $rows;
}

function article(PDO $db, int $id, bool $allowDraft = false): array {
    $a = query($db, articleSelect() . ' WHERE a.id=?', [$id])->fetch();
    if (!$a || (!$allowDraft && ($a['status'] ?? 'published') !== 'published')) {
        reply(404, ['message' => 'Berita tidak ditemukan']);
    }
    return attachImages($db, [$a])[0];
}

function validateHttpsImage(string $url): void {
    if (strlen($url) > 500 || !filter_var($url, FILTER_VALIDATE_URL) || parse_url($url, PHP_URL_SCHEME) !== 'https') {
        reply(422, ['message' => 'Semua URL gambar harus menggunakan HTTPS yang valid']);
    }
}

function articleFields(PDO $db, array $b): array {
    $title = field($b, 'title');
    $content = field($b, 'content');
    $cat = (int)($b['category_id'] ?? 0);
    if (mb_strlen($title) < 5 || mb_strlen($title) > 180 || mb_strlen($content) < 20 || mb_strlen($content) > 20000) {
        reply(422, ['message' => 'Judul 5–180 dan isi 20–20000 karakter']);
    }
    if (!query($db, 'SELECT id FROM categories WHERE id=?', [$cat])->fetch()) {
        reply(422, ['message' => 'Kategori tidak valid']);
    }

    $images = [];
    if (isset($b['images']) && is_array($b['images'])) {
        foreach ($b['images'] as $raw) {
            if (!is_string($raw)) continue;
            $u = trim($raw);
            if ($u === '') continue;
            validateHttpsImage($u);
            if (!in_array($u, $images, true)) {
                $images[] = $u;
            }
        }
    } else {
        $single = field($b, 'image_url');
        if ($single !== '') {
            validateHttpsImage($single);
            $images[] = $single;
        }
    }

    if (count($images) > 10) {
        reply(422, ['message' => 'Maksimal 10 gambar per berita']);
    }

    $status = field($b, 'status');
    if ($status === '') $status = 'published';
    if (!in_array($status, ['published', 'draft'], true)) {
        reply(422, ['message' => 'Status berita tidak valid']);
    }

    $headline = (!empty($b['is_headline']) && $status === 'published') ? 1 : 0;
    $cover = $images[0] ?? null;

    return [
        'fields' => [$cat, $title, $content, $cover, $status, $headline],
        'images' => $images,
    ];
}

function syncArticleImages(PDO $db, int $articleId, array $images): void {
    query($db, 'DELETE FROM article_images WHERE article_id=?', [$articleId]);
    foreach ($images as $idx => $url) {
        query(
            $db,
            'INSERT INTO article_images(article_id,image_url,sort_order) VALUES(?,?,?)',
            [$articleId, $url, $idx]
        );
    }
}

function moderateComment(string $text): array {
    // 1. Deteksi tautan atau kontak promosi spam
    if (preg_match('/(https?:\/\/|www\.|wa\.me\/|t\.me\/|bit\.ly\/|\b[a-z0-9-]+\.(xyz|top|vip|bet|casino|slot)\b)/iu', $text)) {
        return [
            'status' => 'flagged',
            'reason' => 'Filter otomatis: terdeteksi tautan atau promosi spam',
        ];
    }

    // 2. Normalisasi teks (leetspeak & huruf berulang ekstrem) untuk cek kata kasar / judi / spam
    $norm = mb_strtolower($text);
    $norm = strtr($norm, ['0' => 'o', '1' => 'i', '3' => 'e', '4' => 'a', '5' => 's', '@' => 'a', '$' => 's']);
    $norm = preg_replace('/(.)\1{2,}/u', '$1', $norm) ?? $norm;

    $badWords = [
        'bodoh', 'tolol', 'goblok', 'anjing', 'anjir', 'bangsat', 'bajingan',
        'keparat', 'sampah', 'bego', 'idiot', 'kampret', 'kontol', 'memek',
        'ngentot', 'asu', 'jancok', 'penipu', 'scam', 'slot', 'gacor',
        'judol', 'judi', 'togel', 'maxwin', 'kasino', 'porn', 'bokep', 'xxx',
    ];
    $pattern = '/\b(' . implode('|', array_map(fn($w) => preg_quote($w, '/'), $badWords)) . ')\b/iu';
    if (preg_match($pattern, $norm, $m)) {
        return [
            'status' => 'flagged',
            'reason' => 'Filter otomatis: kata tidak pantas ("' . $m[1] . '")',
        ];
    }

    // 3. Deteksi spam pengulangan karakter berlebih
    if (preg_match('/(.)\1{7,}/u', $text)) {
        return [
            'status' => 'flagged',
            'reason' => 'Filter otomatis: pengulangan karakter berlebihan',
        ];
    }

    return ['status' => 'approved', 'reason' => null];
}
