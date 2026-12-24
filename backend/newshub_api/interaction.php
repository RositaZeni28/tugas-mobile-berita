<?php
if ($action === 'comments') {
    if ($method === 'GET') {
        $u = currentUser($db, true);
        $isAdmin = $u && $u['role'] === 'admin';
        article($db, $id, $isAdmin);

        $uid = $u ? (int)$u['id'] : 0;
        $sql = "SELECT m.*, u.name, u.role AS user_role, pu.name AS parent_user_name,
                " . ($uid > 0 ? "(SELECT 1 FROM comment_reports cr WHERE cr.comment_id=m.id AND cr.user_id=$uid)" : "0") . " AS reported_by_me
                FROM comments m
                JOIN users u ON m.user_id = u.id
                LEFT JOIN comments pm ON pm.id = m.parent_id
                LEFT JOIN users pu ON pu.id = pm.user_id
                WHERE m.article_id = ?";
        $params = [$id];

        if (!$isAdmin) {
            if ($uid > 0) {
                $sql .= " AND (m.status = 'approved' OR m.user_id = ?)";
                $params[] = $uid;
            } else {
                $sql .= " AND m.status = 'approved'";
            }
        }
        $sql .= ' ORDER BY m.id ASC';

        $rows = query($db, $sql, $params)->fetchAll();
        foreach ($rows as &$r) {
            $r['reported_by_me'] = (bool)($r['reported_by_me'] ?? false);
        }
        unset($r);
        reply(200, ['data' => $rows]);
    }

    if ($method === 'POST') {
        // Baik member maupun admin (Redaksi) dapat mengirim komentar & membalas
        $u = currentUser($db);
        $isAdmin = $u['role'] === 'admin';
        article($db, $id, $isAdmin);

        $b = input();
        $text = field($b, 'comment');
        if (mb_strlen($text) < 1 || mb_strlen($text) > 1000) {
            reply(422, ['message' => 'Komentar 1–1000 karakter']);
        }

        $parentId = isset($b['parent_id']) && (int)$b['parent_id'] > 0 ? (int)$b['parent_id'] : null;
        if ($parentId !== null) {
            $parent = query($db, 'SELECT id, status FROM comments WHERE id=? AND article_id=?', [$parentId, $id])->fetch();
            if (!$parent || (!$isAdmin && $parent['status'] !== 'approved')) {
                reply(422, ['message' => 'Komentar yang dibalas tidak ditemukan']);
            }
        }

        $mod = $isAdmin ? ['status' => 'approved', 'reason' => null] : moderateComment($text);
        query(
            $db,
            'INSERT INTO comments(user_id,article_id,parent_id,comment,status,flag_reason) VALUES(?,?,?,?,?,?)',
            [$u['id'], $id, $parentId, $text, $mod['status'], $mod['reason']]
        );

        $msg = $mod['status'] === 'approved'
            ? 'Komentar dikirim'
            : 'Komentar terfilter otomatis dan menunggu peninjauan moderator.';
        reply(201, ['message' => $msg, 'status' => $mod['status']]);
    }

    if ($method === 'DELETE') {
        // ID di sini adalah ID komentar, bukan ID artikel.
        $u = currentUser($db);
        $m = query($db, 'SELECT user_id FROM comments WHERE id=?', [$id])->fetch();
        if (!$m) reply(404, ['message' => 'Komentar tidak ditemukan']);
        if ($u['role'] !== 'admin' && (int)$u['id'] !== (int)$m['user_id']) {
            reply(403, ['message' => 'Bukan komentar Anda']);
        }
        query($db, 'DELETE FROM comments WHERE id=?', [$id]);
        reply(200, ['message' => 'Komentar dihapus']);
    }
}

if ($action === 'report_comment' && $method === 'POST') {
    $u = requireRole($db, 'member');
    if ($id < 1) reply(422, ['message' => 'ID komentar wajib']);

    $m = query(
        $db,
        'SELECT m.id, m.user_id, u.role AS author_role FROM comments m JOIN users u ON u.id=m.user_id WHERE m.id=?',
        [$id]
    )->fetch();
    if (!$m) reply(404, ['message' => 'Komentar tidak ditemukan']);
    if ((int)$m['user_id'] === (int)$u['id']) {
        reply(422, ['message' => 'Tidak dapat melaporkan komentar Anda sendiri']);
    }
    if ($m['author_role'] === 'admin') {
        reply(422, ['message' => 'Tanggapan resmi Redaksi tidak dapat dilaporkan']);
    }

    if (query($db, 'SELECT 1 FROM comment_reports WHERE user_id=? AND comment_id=?', [$u['id'], $id])->fetchColumn()) {
        reply(409, ['message' => 'Anda sudah melaporkan komentar ini']);
    }

    $reason = field(input(), 'reason');
    if ($reason === '' || mb_strlen($reason) > 150) {
        $reason = 'Konten tidak pantas';
    }

    query($db, 'INSERT INTO comment_reports(user_id,comment_id,reason) VALUES(?,?,?)', [$u['id'], $id, $reason]);
    query(
        $db,
        "UPDATE comments SET report_count = report_count + 1, status = 'flagged', flag_reason = ? WHERE id = ?",
        ['Dilaporkan pembaca: ' . $reason, $id]
    );
    reply(200, ['message' => 'Komentar dilaporkan ke moderator. Terima kasih!']);
}

if ($action === 'reactions' && $method === 'PUT') {
    $u = requireRole($db, 'member');
    article($db, $id);
    $type = field(input(), 'reaction_type');
    if (!in_array($type, ['like', 'dislike', 'none'], true)) reply(422, ['message' => 'Reaksi tidak valid']);
    if ($type === 'none') query($db, 'DELETE FROM reactions WHERE user_id=? AND article_id=?', [$u['id'], $id]);
    else query($db, 'INSERT INTO reactions(user_id,article_id,reaction_type) VALUES(?,?,?) ON DUPLICATE KEY UPDATE reaction_type=?', [$u['id'], $id, $type, $type]);
    reply(200, ['message' => 'Reaksi diperbarui']);
}

if ($action === 'bookmarks') {
    $u = requireRole($db, 'member');
    if ($method === 'GET') {
        $rows = query(
            $db,
            articleSelect() . " JOIN bookmarks b ON b.article_id=a.id WHERE b.user_id=? AND a.status='published' ORDER BY a.id DESC",
            [$u['id']]
        )->fetchAll();
        reply(200, ['data' => attachImages($db, $rows)]);
    }
    article($db, $id);
    if ($method === 'PUT') {
        query($db, 'INSERT IGNORE INTO bookmarks(user_id,article_id) VALUES(?,?)', [$u['id'], $id]);
        reply(200, ['message' => 'Berita disimpan']);
    }
    if ($method === 'DELETE') {
        query($db, 'DELETE FROM bookmarks WHERE user_id=? AND article_id=?', [$u['id'], $id]);
        reply(200, ['message' => 'Bookmark dihapus']);
    }
}
