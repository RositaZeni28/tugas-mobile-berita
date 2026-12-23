<?php
if ($action === 'stats' && $method === 'GET') {
    requireRole($db, 'admin');
    $data = [
        'articles' => (int)query($db, "SELECT COUNT(*) FROM articles WHERE status='published'")->fetchColumn(),
        'drafts' => (int)query($db, "SELECT COUNT(*) FROM articles WHERE status='draft'")->fetchColumn(),
        'categories' => (int)query($db, 'SELECT COUNT(*) FROM categories')->fetchColumn(),
        'members' => (int)query($db, "SELECT COUNT(*) FROM users WHERE role='member'")->fetchColumn(),
        'comments' => (int)query($db, "SELECT COUNT(*) FROM comments WHERE status='approved'")->fetchColumn(),
        'flagged_comments' => (int)query($db, "SELECT COUNT(*) FROM comments WHERE status IN ('flagged','pending')")->fetchColumn(),
        'reactions' => (int)query($db, 'SELECT COUNT(*) FROM reactions')->fetchColumn(),
        'total_views' => (int)query($db, 'SELECT COALESCE(SUM(views),0) FROM articles')->fetchColumn(),
    ];
    reply(200, ['data' => $data]);
}

if ($action === 'moderation') {
    requireRole($db, 'admin');
    if ($method === 'GET') {
        $rows = query(
            $db,
            "SELECT m.*, u.name, u.role AS user_role, a.title, pu.name AS parent_user_name
             FROM comments m
             JOIN users u ON u.id = m.user_id
             JOIN articles a ON a.id = m.article_id
             LEFT JOIN comments pm ON pm.id = m.parent_id
             LEFT JOIN users pu ON pu.id = pm.user_id
             ORDER BY CASE WHEN m.status IN ('flagged','pending') THEN 0 ELSE 1 END, m.id DESC"
        )->fetchAll();
        reply(200, ['data' => $rows]);
    }

    if ($method === 'PUT') {
        if ($id < 1) reply(422, ['message' => 'ID komentar wajib']);
        if (!query($db, 'SELECT id FROM comments WHERE id=?', [$id])->fetch()) {
            reply(404, ['message' => 'Komentar tidak ditemukan']);
        }
        query($db, "UPDATE comments SET status='approved', flag_reason=NULL, report_count=0 WHERE id=?", [$id]);
        query($db, 'DELETE FROM comment_reports WHERE comment_id=?', [$id]);
        reply(200, ['message' => 'Komentar disetujui dan ditampilkan ke publik']);
    }
}

if ($action === 'members') {
    requireRole($db, 'admin');
    if ($method === 'GET') reply(200, ['data' => query($db, "SELECT id,name,email,created_at FROM users WHERE role='member' ORDER BY id DESC")->fetchAll()]);
    if ($method === 'DELETE') {
        $s = query($db, "DELETE FROM users WHERE id=? AND role='member'", [$id]);
        if (!$s->rowCount()) reply(404, ['message' => 'Member tidak ditemukan']);
        reply(200, ['message' => 'Member dihapus']);
    }
}
