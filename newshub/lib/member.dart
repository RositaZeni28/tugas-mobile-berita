import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'reader.dart';

class InteractiveDetail extends StatefulWidget {
  final int id; final Future<bool> Function() login;
  const InteractiveDetail(this.id,{super.key,required this.login});
  @override State<InteractiveDetail> createState()=>_InteractiveDetailState();
}
class _InteractiveDetailState extends State<InteractiveDetail> {
  final comment=TextEditingController();
  late Future<List<dynamic>> future; bool busy=false;
  @override void initState(){super.initState();reload();}
  @override void dispose(){comment.dispose();super.dispose();}
  void reload(){future=Future.wait([api.detail(widget.id),api.list('comments',id:widget.id)]);}
  Future<void> action(String method,String endpoint,{int? id,Json? body}) async {
    if(!api.member){
      if(api.admin){notice(context,'Interaksi hanya tersedia untuk member.');return;}
      final ok=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Gabung dengan NewsHub'),content:const Text('Masuk atau daftar untuk berinteraksi dengan berita.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Nanti')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Masuk / Daftar'))]));
      if(ok==true&&mounted){await widget.login();if(mounted)setState(reload);} // Tekan aksi lagi setelah login.
      return;
    }
    if(!mounted)return;
    setState(()=>busy=true);
    try{await api.request(method,endpoint,id:id??widget.id,body:body);if(mounted){if(endpoint=='comments'&&method=='POST')comment.clear();setState(reload);}}catch(e){if(mounted)notice(context,e);}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('NewsHub.')),body:FutureBuilder<List<dynamic>>(future:future,builder:(c,s){
    if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return LoadError(s.error!,()=>setState(reload));
    final a=s.data![0] as Json; final comments=s.data![1] as List<Json>;
    final reaction=str(a['my_reaction']); final saved=a['bookmarked']==true;
    return ListView(padding:const EdgeInsets.all(20),children:[ArticleBody(a),Wrap(spacing:8,runSpacing:8,children:[FilterChip(label:Text('${a['likes']} Like'),avatar:const Icon(Icons.thumb_up_alt_outlined,size:18),selected:reaction=='like',onSelected:busy?null:(_)=>action('PUT','reactions',body:{'reaction_type':reaction=='like'?'none':'like'})),FilterChip(label:Text('${a['dislikes']} Dislike'),avatar:const Icon(Icons.thumb_down_alt_outlined,size:18),selected:reaction=='dislike',onSelected:busy?null:(_)=>action('PUT','reactions',body:{'reaction_type':reaction=='dislike'?'none':'dislike'})),ActionChip(avatar:Icon(saved?Icons.bookmark:Icons.bookmark_border),label:Text(saved?'Tersimpan':'Simpan'),onPressed:busy?null:()=>action(saved?'DELETE':'PUT','bookmarks'))]),const SizedBox(height:12),const Divider(),Text('Diskusi (${comments.length})',style:const TextStyle(fontSize:23,fontWeight:FontWeight.w800)),const SizedBox(height:12),if(api.member)...[TextField(controller:comment,maxLength:1000,maxLines:3,decoration:const InputDecoration(hintText:'Tulis komentar Anda...')),Align(alignment:Alignment.centerRight,child:FilledButton.icon(onPressed:busy?null:(){if(comment.text.trim().isEmpty){notice(context,'Komentar tidak boleh kosong');return;}action('POST','comments',body:{'comment':comment.text});},icon:const Icon(Icons.send),label:const Text('Kirim')))]else if(!api.admin)OutlinedButton.icon(onPressed:busy?null:()=>action('POST','comments'),icon:const Icon(Icons.login),label:const Text('Masuk untuk berkomentar')),if(comments.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('Belum ada komentar.')),...comments.map((m)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person_outline)),title:Text(str(m['name']),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text('${m['comment']}\n${m['created_at']}'),trailing:api.member&&number(m['user_id'])==number(api.user?['id'])?IconButton(icon:const Icon(Icons.delete_outline),onPressed:busy?null:()async{if(await confirm(context,'Hapus komentar?','Komentar Anda akan dihapus.')&&mounted)await action('DELETE','comments',id:number(m['id']));}):null))) ]);
  }));
}