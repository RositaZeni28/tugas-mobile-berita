import 'package:flutter/material.dart';
import 'api.dart';
import 'reader.dart';
import 'ui.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late Future<Json> future;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.request('GET', 'stats');
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: future,
    builder: (c, s) {
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.hasError) return LoadError(s.error!, () => setState(reload));
      final data = s.data!['data'] as Map;
      final flagged = number(data['flagged_comments']);
      const keys = [
        'articles',
        'drafts',
        'total_views',
        'flagged_comments',
        'comments',
        'members',
        'categories',
        'reactions',
      ];
      const labels = [
        'Berita Terbit',
        'Draft Berita',
        'Total Dibaca',
        'Perlu Moderasi',
        'Komentar Publik',
        'Member',
        'Kategori',
        'Reaksi',
      ];
      const icons = [
        Icons.newspaper,
        Icons.edit_note_outlined,
        Icons.visibility_outlined,
        Icons.gpp_maybe_outlined,
        Icons.chat_bubble_outline,
        Icons.people,
        Icons.category,
        Icons.thumb_up_alt_outlined,
      ];
      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'REDAKSI / CONTROL CENTER',
                  style: TextStyle(color: Colors.white70, letterSpacing: 1.2),
                ),
                const SizedBox(height: 12),
                Text(
                  'Halo, ${api.user?['name']}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Kelola konten, galeri berita, dan moderasi komunitas NewsHub.',
                  style: TextStyle(color: Colors.white70),
                ),
                if (flagged > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$flagged komentar tertahan filter/laporan dan menunggu tinjauan di tab Moderasi.',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ringkasan portal',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                onPressed: () => setState(reload),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 680;
              return GridView.count(
                crossAxisCount: wide ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: wide ? 1.45 : 1.25,
                children: List.generate(keys.length, (i) {
                  final isAlert = keys[i] == 'flagged_comments' && flagged > 0;
                  return Card(
                    color: isAlert
                        ? Colors.orange.withValues(alpha: 0.14)
                        : cardOf(context),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            icons[i],
                            color: isAlert ? Colors.orange : blue,
                          ),
                          Text(
                            '${number(data[keys[i]])}',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              color: isAlert ? Colors.orange : null,
                            ),
                          ),
                          Text(labels[i]),
                        ],
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      );
    },
  );
}

class ManagePage extends StatefulWidget {
  final String type;
  final OpenArticle? openArticle;
  const ManagePage(this.type, {super.key, this.openArticle});
  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  late Future<List<Json>> future;
  bool busy = false;
  String filter = 'all';

  bool get news => widget.type == 'articles';
  bool get cats => widget.type == 'categories';
  bool get moderation => widget.type == 'moderation';
  String get label => news
      ? 'Berita'
      : cats
      ? 'Kategori'
      : moderation
      ? 'Moderasi Komentar'
      : 'Member';

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.list(
      widget.type,
      params: news ? const {'all': '1'} : null,
    );
  }

  Future<void> _openDetail(int articleId) async {
    if (widget.openArticle != null) {
      await widget.openArticle!(context, articleId);
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BasicDetail(articleId)),
      );
    }
    if (mounted) setState(reload);
  }

  Future<void> edit([Json? row]) async {
    if (news) {
      final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ArticleEditor(row: row)),
      );
      if (changed == true && mounted) setState(reload);
      return;
    }
    if (!cats) return;
    final value = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        initial: str(row?['name']),
        title: row == null ? 'Kategori baru' : 'Edit kategori',
      ),
    );
    if (value == null || !mounted) return;
    setState(() => busy = true);
    try {
      await api.request(
        row == null ? 'POST' : 'PUT',
        'categories',
        id: row == null ? null : number(row['id']),
        body: {'name': value},
      );
      if (mounted) {
        notice(context, 'Kategori disimpan');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> approveComment(Json row) async {
    setState(() => busy = true);
    try {
      final r = await api.request('PUT', 'moderation', id: number(row['id']));
      if (mounted) {
        notice(context, str(r['message']));
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(Json row) async {
    if (!await confirm(
          context,
          'Hapus ${moderation ? "Komentar" : label}?',
          'Data terkait dapat ikut terhapus. Lanjutkan?',
        ) ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    try {
      await api.request(
        'DELETE',
        moderation ? 'comments' : widget.type,
        id: number(row['id']),
      );
      if (mounted) {
        notice(context, 'Data dihapus');
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  List<Json> _applyFilter(List<Json> rows) {
    if (news) {
      if (filter == 'published') {
        return rows.where((r) => str(r['status']) != 'draft').toList();
      }
      if (filter == 'draft') {
        return rows.where((r) => str(r['status']) == 'draft').toList();
      }
      if (filter == 'headline') {
        return rows
            .where(
              (r) =>
                  r['is_headline'] == true || number(r['is_headline']) == 1,
            )
            .toList();
      }
    } else if (moderation) {
      if (filter == 'flagged') {
        return rows.where((r) => str(r['status']) != 'approved').toList();
      }
      if (filter == 'approved') {
        return rows.where((r) => str(r['status']) == 'approved').toList();
      }
    }
    return rows;
  }

  Widget _buildModerationCard(Json row) {
    final isApproved = str(row['status']) == 'approved';
    final isRedaksi = str(row['user_role']) == 'admin';
    final reason = str(row['flag_reason']);
    final parentName = str(row['parent_user_name']);

    return Card(
      color: !isApproved
          ? Colors.orange.withValues(alpha: 0.09)
          : cardOf(context),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        str(row['name']),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      if (isRedaksi) const RedaksiBadge(),
                      StatusPill(
                        isApproved ? 'DISETUJUI' : 'PERLU TINJAUAN',
                        isApproved ? Colors.green : Colors.orange,
                        icon: isApproved
                            ? Icons.check_circle_outline
                            : Icons.gpp_maybe_outlined,
                      ),
                    ],
                  ),
                ),
                Text(
                  str(row['created_at']).split(' ').first,
                  style: TextStyle(fontSize: 11, color: mutedOf(context)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => _openDetail(number(row['article_id'])),
              child: Text(
                '📰 ${row['title']}',
                style: const TextStyle(
                  fontSize: 12,
                  color: blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (parentName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  '↪ Balasan untuk @$parentName',
                  style: TextStyle(fontSize: 12, color: mutedOf(context)),
                ),
              ),
            const SizedBox(height: 8),
            Text(str(row['comment'])),
            if (reason.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.end,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: busy
                      ? null
                      : () => _openDetail(number(row['article_id'])),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Buka Diskusi'),
                ),
                if (!isApproved)
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, 36),
                    ),
                    onPressed: busy ? null : () => approveComment(row),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Setujui'),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: Colors.redAccent,
                  ),
                  onPressed: busy ? null : () => remove(row),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleTile(Json row) {
    final isDraft = str(row['status']) == 'draft';
    final isHeadline =
        row['is_headline'] == true || number(row['is_headline']) == 1;
    final imgs = imageList(row);

    return Card(
      child: ListTile(
        onTap: () => _openDetail(number(row['id'])),
        leading: SizedBox(
          width: 58,
          height: 58,
          child: Stack(
            children: [
              NewsImage(
                imgs.isEmpty ? '' : imgs.first,
                height: 58,
              ),
              if (imgs.length > 1)
                Positioned(
                  right: 3,
                  bottom: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${imgs.length}📷',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        title: Text(
          str(row['title']),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  str(row['category']),
                  style: const TextStyle(fontSize: 12),
                ),
                if (isDraft)
                  const StatusPill('DRAFT', Colors.orange)
                else
                  const StatusPill('TERBIT', Colors.green),
                if (isHeadline)
                  const StatusPill('HEADLINE', Colors.amber, icon: Icons.star),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '👁️ ${number(row['views'])} dibaca • 👍 ${row['likes']} • 💬 ${row['comment_count']}',
              style: TextStyle(fontSize: 11, color: mutedOf(context)),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          enabled: !busy,
          onSelected: (v) {
            if (v == 'edit') {
              edit(row);
            } else {
              remove(row);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Hapus')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Kelola $label',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: busy ? null : () => setState(reload),
              icon: const Icon(Icons.refresh),
            ),
            if (news || cats)
              FilledButton.icon(
                onPressed: busy ? null : () => edit(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah'),
              ),
          ],
        ),
      ),
      if (news || moderation)
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: (news
                    ? const [
                        ('all', 'Semua'),
                        ('published', 'Terbit'),
                        ('draft', 'Draft'),
                        ('headline', 'Headline'),
                      ]
                    : const [
                        ('all', 'Semua'),
                        ('flagged', 'Perlu Tinjauan'),
                        ('approved', 'Disetujui'),
                      ])
                .map(
                  (opt) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(opt.$2),
                      selected: filter == opt.$1,
                      onSelected: (_) => setState(() => filter = opt.$1),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      Expanded(
        child: FutureBuilder<List<Json>>(
          future: future,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.hasError) return LoadError(s.error!, () => setState(reload));
            final filtered = _applyFilter(s.data!);
            if (filtered.isEmpty) {
              return const Center(child: Text('Belum ada data pada filter ini.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
              itemCount: filtered.length,
              itemBuilder: (c, i) {
                final row = filtered[i];
                if (moderation) return _buildModerationCard(row);
                if (news) return _buildArticleTile(row);
                return Card(
                  child: ListTile(
                    leading: Icon(
                      cats ? Icons.category_outlined : Icons.person_outline,
                    ),
                    title: Text(
                      str(row['name']),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: cats
                        ? null
                        : Text(
                            str(row['email']),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                    trailing: PopupMenuButton<String>(
                      enabled: !busy,
                      onSelected: (v) {
                        if (v == 'edit') {
                          edit(row);
                        } else {
                          remove(row);
                        }
                      },
                      itemBuilder: (_) => [
                        if (cats)
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );
}

class NameDialog extends StatefulWidget {
  final String initial, title;
  const NameDialog({super.key, required this.initial, required this.title});
  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final ctrl = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: ctrl,
      maxLength: 60,
      decoration: const InputDecoration(labelText: 'Nama'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, ctrl.text),
        child: const Text('Simpan'),
      ),
    ],
  );
}

class ArticleEditor extends StatefulWidget {
  final Json? row;
  const ArticleEditor({super.key, this.row});
  @override
  State<ArticleEditor> createState() => _ArticleEditorState();
}

class _ArticleEditorState extends State<ArticleEditor> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: str(widget.row?['title']));
  late final content = TextEditingController(text: str(widget.row?['content']));
  final List<TextEditingController> _imageCtrls = [];
  late Future<List<Json>> cats;
  int? category;
  late String status;
  late bool isHeadline;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    category = widget.row == null ? null : number(widget.row!['category_id']);
    status = str(widget.row?['status']) == 'draft' ? 'draft' : 'published';
    isHeadline =
        widget.row?['is_headline'] == true ||
        number(widget.row?['is_headline']) == 1;
    final initialImages = imageList(widget.row);
    if (initialImages.isEmpty) {
      _imageCtrls.add(TextEditingController());
    } else {
      for (final url in initialImages) {
        _imageCtrls.add(TextEditingController(text: url));
      }
    }
    cats = api.list('categories');
  }

  @override
  void dispose() {
    title.dispose();
    content.dispose();
    for (final c in _imageCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _validImages => _imageCtrls
      .map((c) => c.text.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  void _addImageField() {
    if (_imageCtrls.length >= 10) {
      notice(context, 'Maksimal 10 gambar dalam satu slideshow');
      return;
    }
    setState(() => _imageCtrls.add(TextEditingController()));
  }

  void _removeImageField(int index) {
    if (_imageCtrls.length <= 1) {
      setState(() => _imageCtrls.first.clear());
      return;
    }
    setState(() {
      final ctrl = _imageCtrls.removeAt(index);
      ctrl.dispose();
    });
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final imgs = _validImages;
    setState(() => busy = true);
    try {
      await api.request(
        widget.row == null ? 'POST' : 'PUT',
        'articles',
        id: widget.row == null ? null : number(widget.row!['id']),
        body: {
          'title': title.text,
          'content': content.text,
          'images': imgs,
          'image_url': imgs.isEmpty ? '' : imgs.first,
          'category_id': category,
          'status': status,
          'is_headline': status == 'published' && isHeadline,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.row == null ? 'Tulis berita' : 'Edit berita'),
    ),
    body: FutureBuilder<List<Json>>(
      future: cats,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.hasError) {
          return LoadError(
            s.error!,
            () => setState(() => cats = api.list('categories')),
          );
        }
        final rows = s.data!;
        final selected = rows.any((r) => number(r['id']) == category)
            ? category
            : null;
        final previewImages = _validImages;

        return Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Ruang redaksi',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: title,
                maxLength: 180,
                decoration: const InputDecoration(labelText: 'Judul berita'),
                validator: (v) =>
                    (v ?? '').trim().length < 5 ? 'Minimal 5 karakter' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: selected,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: rows
                    .map(
                      (r) => DropdownMenuItem(
                        value: number(r['id']),
                        child: Text(str(r['name'])),
                      ),
                    )
                    .toList(),
                onChanged: busy ? null : (v) => setState(() => category = v),
                validator: (v) => v == null ? 'Pilih kategori' : null,
              ),
              const SizedBox(height: 16),
              const Text(
                'Status Publikasi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'published',
                    icon: Icon(Icons.public),
                    label: Text('Terbitkan'),
                  ),
                  ButtonSegment(
                    value: 'draft',
                    icon: Icon(Icons.edit_note),
                    label: Text('Simpan Draft'),
                  ),
                ],
                selected: {status},
                onSelectionChanged: busy
                    ? null
                    : (v) => setState(() {
                        status = v.first;
                        if (status == 'draft') isHeadline = false;
                      }),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: SwitchListTile(
                  title: const Text(
                    'Jadikan Headline Utama (Top Story)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    status == 'draft'
                        ? 'Tersedia ketika status berita diterbitkan'
                        : 'Sematkan berita ini di posisi paling atas beranda',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: status == 'published' && isHeadline,
                  onChanged: busy || status == 'draft'
                      ? null
                      : (v) => setState(() => isHeadline = v),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Galeri / Slideshow (${previewImages.length} gambar)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : _addImageField,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Tambah Gambar'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Tambahkan 2–3 gambar atau lebih untuk menampilkan slideshow otomatis pada berita.',
                style: TextStyle(fontSize: 12, color: mutedOf(context)),
              ),
              const SizedBox(height: 10),
              ...List.generate(
                _imageCtrls.length,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _imageCtrls[i],
                          decoration: InputDecoration(
                            labelText: i == 0
                                ? 'URL Gambar #1 (Sampul Utama - HTTPS)'
                                : 'URL Gambar #${i + 1} (HTTPS)',
                            prefixIcon: const Icon(Icons.link),
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            if (t.isEmpty) return null;
                            if (!t.startsWith('https://')) {
                              return 'Gunakan URL diawali https://';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Hapus gambar ini',
                        onPressed: busy ? null : () => _removeImageField(i),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                    ],
                  ),
                ),
              ),
              NewsSlideshow(
                previewImages,
                height: 185,
                key: ValueKey(previewImages.join('|')),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: content,
                minLines: 8,
                maxLines: 15,
                maxLength: 20000,
                decoration: const InputDecoration(
                  labelText: 'Isi berita',
                  alignLabelWithHint: true,
                ),
                validator: (v) =>
                    (v ?? '').trim().length < 20 ? 'Minimal 20 karakter' : null,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy ? null : save,
                icon: Icon(
                  status == 'draft' ? Icons.save_outlined : Icons.publish,
                ),
                label: Text(
                  busy
                      ? 'Menyimpan...'
                      : status == 'draft'
                      ? 'Simpan sebagai Draft'
                      : 'Simpan dan Terbitkan',
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
