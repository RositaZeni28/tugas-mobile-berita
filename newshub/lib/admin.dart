import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'reader.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override State<Dashboard> createState()=>_DashboardState();
}
class _DashboardState extends State<Dashboard> {
  late Future<Json> future;
  @override void initState(){super.initState();reload();}
  void reload(){future=api.request('GET','stats');}
  @override Widget build(BuildContext context)=>FutureBuilder<Json>(future:future,builder:(c,s){
    if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return LoadError(s.error!,()=>setState(reload));
    final data=s.data!['data'] as Map;
    const keys=['articles','categories','members','comments','reactions'];
    const labels=['Berita','Kategori','Member','Komentar','Reaksi'];
    const icons=[Icons.newspaper,Icons.category,Icons.people,Icons.chat_bubble_outline,Icons.thumb_up_alt_outlined];
    return ListView(padding:const EdgeInsets.all(18),children:[Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('REDAKSI / CONTROL CENTER',style:TextStyle(color:Colors.white70,letterSpacing:1.2)),const SizedBox(height:12),Text('Halo, ${api.user?['name']}',style:const TextStyle(color:Colors.white,fontSize:28,fontWeight:FontWeight.bold)),const Text('Kelola konten dan komunitas NewsHub.',style:TextStyle(color:Colors.white70))])),const SizedBox(height:20),Row(children:[const Expanded(child:Text('Ringkasan portal',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold))),IconButton(onPressed:()=>setState(reload),icon:const Icon(Icons.refresh))]),GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),childAspectRatio:1.2,children:List.generate(keys.length,(i)=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icons[i],color:blue),Text('${data[keys[i]]}',style:const TextStyle(fontSize:28,fontWeight:FontWeight.w900)),Text(labels[i])])))))]);
  });
}
class ManagePage extends StatefulWidget {
  final String type;
  const ManagePage(this.type,{super.key});
  @override State<ManagePage> createState()=>_ManagePageState();
}
class _ManagePageState extends State<ManagePage> {
  late Future<List<Json>> future;
  bool busy=false;
  bool get news=>widget.type=='articles';
  bool get cats=>widget.type=='categories';
  bool get moderation=>widget.type=='moderation';
  String get label=>news?'Berita':cats?'Kategori':moderation?'Komentar':'Member';
  @override void initState(){super.initState();reload();}
  void reload(){future=api.list(widget.type);}
  Future<void> edit([Json? row]) async {
    if(news){final changed=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>ArticleEditor(row:row)));if(changed==true&&mounted)setState(reload);return;}
    if(!cats)return;
    final value=await showDialog<String>(context:context,builder:(_)=>NameDialog(initial:str(row?['name']),title:row==null?'Kategori baru':'Edit kategori'));
    if(value==null||!mounted)return;
    setState(()=>busy=true);
    try{await api.request(row==null?'POST':'PUT','categories',id:row==null?null:number(row['id']),body:{'name':value});if(mounted){notice(context,'Kategori disimpan');setState(reload);}}catch(e){if(mounted)notice(context,e);}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> remove(Json row) async {
    if(!await confirm(context,'Hapus $label?','Data terkait dapat ikut terhapus. Lanjutkan?')||!mounted)return;
    setState(()=>busy=true);
    try{await api.request('DELETE',moderation?'comments':widget.type,id:number(row['id']));if(mounted){notice(context,'Data dihapus');setState(reload);}}catch(e){if(mounted)notice(context,e);}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Column(children:[Padding(padding:const EdgeInsets.all(16),child:Row(children:[Expanded(child:Text('Kelola $label',style:const TextStyle(fontSize:25,fontWeight:FontWeight.w800))),if(news||cats)FilledButton.icon(onPressed:busy?null:()=>edit(),icon:const Icon(Icons.add),label:const Text('Tambah'))])),Expanded(child:FutureBuilder<List<Json>>(future:future,builder:(c,s){
    if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return LoadError(s.error!,()=>setState(reload));
    if(s.data!.isEmpty)return const Center(child:Text('Belum ada data.'));
    return ListView.builder(padding:const EdgeInsets.symmetric(horizontal:12),itemCount:s.data!.length,itemBuilder:(c,i){final row=s.data![i];return Card(child:ListTile(onTap:news?()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BasicDetail(number(row['id'])))):null,leading:Icon(news?Icons.article_outlined:cats?Icons.category_outlined:moderation?Icons.chat_outlined:Icons.person_outline),title:Text(str(news?row['title']:row['name']),maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text(str(news?row['category']:moderation?'${row['title']}\n${row['comment']}':row['email']),maxLines:3,overflow:TextOverflow.ellipsis),trailing:PopupMenuButton<String>(enabled:!busy,onSelected:(v){if(v=='edit'){edit(row);}else{remove(row);}},itemBuilder:(_)=>[if(news||cats)const PopupMenuItem(value:'edit',child:Text('Edit')),const PopupMenuItem(value:'delete',child:Text('Hapus'))])));});
  }))]);
}
class NameDialog extends StatefulWidget {
  final String initial,title;
  const NameDialog({super.key,required this.initial,required this.title});
  @override State<NameDialog> createState()=>_NameDialogState();
}
class _NameDialogState extends State<NameDialog> {
  late final ctrl=TextEditingController(text:widget.initial);
  @override void dispose(){ctrl.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AlertDialog(title:Text(widget.title),content:TextField(controller:ctrl,maxLength:60,decoration:const InputDecoration(labelText:'Nama')),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(context,ctrl.text),child:const Text('Simpan'))]);
}
class ArticleEditor extends StatefulWidget {
  final Json? row; const ArticleEditor({super.key,this.row});
  @override State<ArticleEditor> createState()=>_ArticleEditorState();
}
class _ArticleEditorState extends State<ArticleEditor> {
  final form=GlobalKey<FormState>();
  late final title=TextEditingController(text:str(widget.row?['title']));
  late final content=TextEditingController(text:str(widget.row?['content']));
  late final image=TextEditingController(text:str(widget.row?['image_url']));
  late Future<List<Json>> cats;
  int? category; bool busy=false;
  @override void initState(){super.initState();category=widget.row==null?null:number(widget.row!['category_id']);cats=api.list('categories');}
  @override void dispose(){title.dispose();content.dispose();image.dispose();super.dispose();}
  Future<void> save() async {
    if(!form.currentState!.validate())return;
    setState(()=>busy=true);
    try{await api.request(widget.row==null?'POST':'PUT','articles',id:widget.row==null?null:number(widget.row!['id']),body:{'title':title.text,'content':content.text,'image_url':image.text,'category_id':category});if(mounted)Navigator.pop(context,true);}catch(e){if(mounted)notice(context,e);}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.row==null?'Tulis berita':'Edit berita')),body:FutureBuilder<List<Json>>(future:cats,builder:(c,s){
    if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return LoadError(s.error!,()=>setState(()=>cats=api.list('categories')));
    final rows=s.data!; final selected=rows.any((r)=>number(r['id'])==category)?category:null;
    return Form(key:form,child:ListView(padding:const EdgeInsets.all(20),children:[const Text('Ruang redaksi',style:TextStyle(fontSize:28,fontWeight:FontWeight.bold)),const SizedBox(height:16),TextFormField(controller:title,maxLength:180,decoration:const InputDecoration(labelText:'Judul berita'),validator:(v)=>(v??'').trim().length<5?'Minimal 5 karakter':null),const SizedBox(height:12),DropdownButtonFormField<int>(value:selected,decoration:const InputDecoration(labelText:'Kategori'),items:rows.map((r)=>DropdownMenuItem(value:number(r['id']),child:Text(str(r['name'])))).toList(),onChanged:busy?null:(v)=>setState(()=>category=v),validator:(v)=>v==null?'Pilih kategori':null),const SizedBox(height:12),TextFormField(controller:image,decoration:const InputDecoration(labelText:'URL gambar HTTPS (opsional)'),onChanged:(_)=>setState((){})),const SizedBox(height:10),NewsImage(image.text,height:140),const SizedBox(height:12),TextFormField(controller:content,minLines:8,maxLines:15,maxLength:20000,decoration:const InputDecoration(labelText:'Isi berita',alignLabelWithHint:true),validator:(v)=>(v??'').trim().length<20?'Minimal 20 karakter':null),const SizedBox(height:16),FilledButton.icon(onPressed:busy?null:save,icon:const Icon(Icons.publish),label:Text(busy?'Menyimpan...':'Simpan dan terbitkan'))]));
  }));
}