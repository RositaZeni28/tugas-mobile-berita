<?php
require __DIR__.'/config.php';
require __DIR__.'/helpers.php';
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
try {
$db=db(); $action=$_GET['action']??''; $method=$_SERVER['REQUEST_METHOD']; $id=(int)($_GET['id']??0);
if($action==='health' && $method==='GET') {query($db,'SELECT 1'); reply(200,['message'=>'PHP dan MySQL terhubung']);}
require __DIR__.'/auth.php';
require __DIR__.'/news.php';
require __DIR__.'/interaction.php';
require __DIR__.'/admin.php';
reply(404,['message'=>'Endpoint atau metode tidak ditemukan']);
} catch(Throwable $e) {
error_log($e->getMessage());
reply(500,['message'=>'Kesalahan server. Periksa log PHP dan MySQL.']);
}