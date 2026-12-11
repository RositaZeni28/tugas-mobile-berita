<?php
if($action==='stats' && $method==='GET') {
    requireRole($db,'admin'); $data=[];
    foreach(['articles','categories','comments','reactions'] as $table) $data[$table]=(int)query($db,'SELECT COUNT(*) FROM '.$table)->fetchColumn();
    $data['members']=(int)query($db,"SELECT COUNT(*) FROM users WHERE role='member'")->fetchColumn(); reply(200,['data'=>$data]);
}
if($action==='moderation' && $method==='GET') {
    requireRole($db,'admin'); reply(200,['data'=>query($db,'SELECT m.*,u.name,a.title FROM comments m JOIN users u ON u.id=m.user_id JOIN articles a ON a.id=m.article_id ORDER BY m.id DESC')->fetchAll()]);
}
if($action==='members') {
    requireRole($db,'admin');
    if($method==='GET') reply(200,['data'=>query($db,"SELECT id,name,email,created_at FROM users WHERE role='member' ORDER BY id DESC")->fetchAll()]);
    if($method==='DELETE') {
        $s=query($db,"DELETE FROM users WHERE id=? AND role='member'",[$id]); if(!$s->rowCount()) reply(404,['message'=>'Member tidak ditemukan']); reply(200,['message'=>'Member dihapus']);
    }
}