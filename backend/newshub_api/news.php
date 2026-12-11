<?php
if($action==='articles') {
    if($method==='GET') {
        if($id>0) {
            $a=article($db,$id); $u=currentUser($db,true); $a['my_reaction']=null; $a['bookmarked']=false;
            if($u && $u['role']==='member') {
                $a['my_reaction']=query($db,'SELECT reaction_type FROM reactions WHERE user_id=? AND article_id=?',[$u['id'],$id])->fetchColumn()?:null;
                $a['bookmarked']=(bool)query($db,'SELECT 1 FROM bookmarks WHERE user_id=? AND article_id=?',[$u['id'],$id])->fetchColumn();
            }
            reply(200,['data'=>$a]);
        }
        reply(200,['data'=>query($db,articleSelect().' ORDER BY a.id DESC')->fetchAll()]);
    }
    $u=requireRole($db,'admin');
    if($method==='POST') {
        $f=articleFields($db,input()); query($db,'INSERT INTO articles(category_id,title,content,image_url,author_id) VALUES(?,?,?,?,?)',array_merge($f,[$u['id']]));
        reply(201,['data'=>article($db,(int)$db->lastInsertId())]);
    }
    if($id<1) reply(422,['message'=>'ID berita wajib']);
    article($db,$id);
    if($method==='PUT') {query($db,'UPDATE articles SET category_id=?,title=?,content=?,image_url=? WHERE id=?',array_merge(articleFields($db,input()),[$id])); reply(200,['data'=>article($db,$id)]);}
    if($method==='DELETE') {query($db,'DELETE FROM articles WHERE id=?',[$id]); reply(200,['message'=>'Berita dihapus']);}
}
if($action==='categories') {
    if($method==='GET') reply(200,['data'=>query($db,'SELECT * FROM categories ORDER BY name')->fetchAll()]);
    requireRole($db,'admin');
    if($method==='POST' || $method==='PUT') {
        $name=field(input(),'name'); if(mb_strlen($name)<2 || mb_strlen($name)>60) reply(422,['message'=>'Nama kategori 2–60 karakter']);
        if($method==='PUT' && !query($db,'SELECT id FROM categories WHERE id=?',[$id])->fetch()) reply(404,['message'=>'Kategori tidak ditemukan']);
        try {if($method==='POST') query($db,'INSERT INTO categories(name) VALUES(?)',[$name]); else query($db,'UPDATE categories SET name=? WHERE id=?',[$name,$id]);}
        catch(PDOException $e){if(($e->errorInfo[1]??0)==1062) reply(409,['message'=>'Kategori sudah ada']); throw $e;}
        reply($method==='POST'?201:200,['message'=>'Kategori disimpan']);
    }
    if($method==='DELETE') {
        try {$s=query($db,'DELETE FROM categories WHERE id=?',[$id]);}
        catch(PDOException $e){if(($e->errorInfo[1]??0)==1451) reply(409,['message'=>'Kategori masih dipakai berita']); throw $e;}
        if(!$s->rowCount()) reply(404,['message'=>'Kategori tidak ditemukan']); reply(200,['message'=>'Kategori dihapus']);
    }
}