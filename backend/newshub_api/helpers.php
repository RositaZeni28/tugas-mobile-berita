<?php
function reply(int $status, array $data): never {
http_response_code($status);
echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
exit;
}
function input(): array {
$b=json_decode(file_get_contents('php://input'),true);
if(!is_array($b)) reply(400,['message'=>'JSON tidak valid']);
return $b;
}
function field(array $b,string $k): string {return is_string($b[$k]??null)?trim($b[$k]):'';}
function query(PDO $db,string $sql,array $p=[]): PDOStatement {
$s=$db->prepare($sql); $s->execute($p); return $s;
}
function currentUser(PDO $db,bool $optional=false): ?array {
$token=$_SERVER['HTTP_X_AUTH_TOKEN']??'';
if($token==='' && $optional) return null;
if(!preg_match('/^[a-f0-9]{64}$/D',$token)) reply(401,['message'=>'Silakan login']);
$u=query($db,'SELECT u.id,u.name,u.email,u.role FROM users u JOIN sessions s ON s.user_id=u.id WHERE s.token_hash=? AND s.expires_at>NOW()',[hash('sha256',$token)])->fetch();
if(!$u) reply(401,['message'=>'Sesi tidak valid atau berakhir']);
return $u;
}
function requireRole(PDO $db,string $role): array {
$u=currentUser($db);
if($u['role']!==$role) reply(403,['message'=>'Hak akses ditolak']);
return $u;
}
function articleSelect(): string {
return "SELECT a.*,c.name AS category,u.name AS author,
(SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='like') AS likes,
(SELECT COUNT(*) FROM reactions r WHERE r.article_id=a.id AND r.reaction_type='dislike') AS dislikes,
(SELECT COUNT(*) FROM comments m WHERE m.article_id=a.id) AS comment_count
FROM articles a JOIN categories c ON c.id=a.category_id JOIN users u ON u.id=a.author_id";
}
function article(PDO $db,int $id): array {
$a=query($db,articleSelect().' WHERE a.id=?',[$id])->fetch();
if(!$a) reply(404,['message'=>'Berita tidak ditemukan']);
return $a;
}
function articleFields(PDO $db,array $b): array {
$title=field($b,'title'); $content=field($b,'content'); $image=field($b,'image_url');
$cat=(int)($b['category_id']??0);
if(mb_strlen($title)<5 || mb_strlen($title)>180 || mb_strlen($content)<20 || mb_strlen($content)>20000) reply(422,['message'=>'Judul 5–180 dan isi 20–20000 karakter']);
if(!query($db,'SELECT id FROM categories WHERE id=?',[$cat])->fetch()) reply(422,['message'=>'Kategori tidak valid']);
if($image!=='' && (strlen($image)>500 || !filter_var($image,FILTER_VALIDATE_URL) || parse_url($image,PHP_URL_SCHEME)!=='https')) reply(422,['message'=>'URL gambar harus HTTPS']);
return [$cat,$title,$content,$image===''?null:$image];
}
