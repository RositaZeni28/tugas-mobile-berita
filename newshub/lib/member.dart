import 'package:flutter/material.dart';
import 'api.dart';
import 'reader.dart';
import 'ui.dart';

class InteractiveDetail extends StatefulWidget {
  final int id;
  final Future<bool> Function() login;
  const InteractiveDetail(this.id, {super.key, required this.login});
  @override
  State<InteractiveDetail> createState() => _InteractiveDetailState();
}

class _InteractiveDetailState extends State<InteractiveDetail> {
  final comment = TextEditingController();
  final commentFocus = FocusNode();
  late Future<List<dynamic>> future;
  bool busy = false;
  Json? replyingTo;

  @override
  void initState() {
    super.initState();
    // Hanya hitung +1 pembaca (track: true) saat halaman berita pertama kali dibuka.
    future = Future.wait([
      api.detail(widget.id, track: true),
      api.list('comments', id: widget.id),
    ]);
  }

  @override
  void dispose() {
    comment.dispose();
    commentFocus.dispose();
    super.dispose();
  }

  void reload() {
    future = Future.wait([
      api.detail(widget.id),
      api.list('comments', id: widget.id),
    ]);
  }

  Future<bool> _ensureLoggedIn({bool memberOnly = false}) async {
    if (api.user == null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Gabung dengan NewsHub'),
          content: const Text(
            'Masuk atau daftar untuk berinteraksi dengan berita.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Masuk / Daftar'),
            ),
          ],
        ),
      );
      if (ok == true && mounted) {
        await widget.login();
        if (mounted) setState(reload);
      }
      return false;
    }
    if (memberOnly && !api.member) {
      notice(context, 'Fitur like & simpan khusus untuk akun member.');
      return false;
    }
    return true;
  }

  Future<void> action(
    String method,
    String endpoint, {
    int? id,
    Json? body,
    bool memberOnly = false,
  }) async {
    if (!await _ensureLoggedIn(memberOnly: memberOnly) || !mounted) return;
    setState(() => busy = true);
    try {
      final res = await api.request(
        method,
        endpoint,
        id: id ?? widget.id,
        body: body,
      );
      if (mounted) {
        if (endpoint == 'comments' && method == 'POST') {
          comment.clear();
          replyingTo = null;
          if (str(res['status']) != 'approved') {
            notice(context, str(res['message']));
          }
        } else if (res['message'] != null &&
            (endpoint == 'report_comment' || endpoint == 'moderation')) {
          notice(context, str(res['message']));
        }
        setState(reload);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _reportComment(Json m) async {
    const reasons = [
      'Kata kasar / SARA',
      'Spam / Promosi judi',
      'Hoaks / Informasi menyesatkan',
      'Pelecehan / Provokasi',
    ];
    final chosen = await showDialog<String>(
      context: context,
      builder: (d) => SimpleDialog(
        title: const Text('Laporkan komentar'),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
            child: Text(
              'Pilih alasan pelaporan untuk ditinjau moderator Redaksi:',
              style: TextStyle(fontSize: 13),
            ),
          ),
          ...reasons.map(
            (r) => SimpleDialogOption(
              onPressed: () => Navigator.pop(d, r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.flag_outlined, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(r)),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: TextButton(
                onPressed: () => Navigator.pop(d),
                child: const Text('Batal'),
              ),
            ),
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    await action(
      'POST',
      'report_comment',
      id: number(m['id']),
      body: {'reason': chosen},
      memberOnly: true,
    );
  }

  /// Menyusun komentar menjadi urutan berjenjang: komentar utama terbaru di atas,
  /// diikuti seluruh balasan (termasuk balasan berantai) secara kronologis di bawahnya.
  List<({Json data, bool isReply})> _buildThreads(List<Json> raw) {
    final byId = <int, Json>{for (final m in raw) number(m['id']): m};

    int rootOf(Json m) {
      var cur = m;
      final visited = <int>{};
      while (number(cur['parent_id']) > 0) {
        final pid = number(cur['parent_id']);
        if (!visited.add(pid) || !byId.containsKey(pid)) break;
        cur = byId[pid]!;
      }
      return number(cur['id']);
    }

    final roots = <Json>[];
    final repliesByRoot = <int, List<Json>>{};
    for (final m in raw) {
      final pid = number(m['parent_id']);
      if (pid == 0 || !byId.containsKey(pid)) {
        roots.add(m);
      } else {
        final rid = rootOf(m);
        (repliesByRoot[rid] ??= []).add(m);
      }
    }

    roots.sort((a, b) => number(b['id']).compareTo(number(a['id'])));
    final out = <({Json data, bool isReply})>[];
    for (final r in roots) {
      out.add((data: r, isReply: false));
      final children = repliesByRoot[number(r['id'])] ?? const [];
      for (final ch in children) {
        out.add((data: ch, isReply: true));
      }
    }
    return out;
  }

  Widget _commentTile(Json m, {required bool isReply}) {
    final id = number(m['id']);
    final isRedaksi = str(m['user_role']) == 'admin';
    final isApproved = str(m['status']) == 'approved' || str(m['status']).isEmpty;
    final isMine =
        api.user != null && number(m['user_id']) == number(api.user?['id']);
    final canDelete = api.admin || (api.member && isMine);
    final canReport =
        api.member && !isMine && !isRedaksi && isApproved;
    final alreadyReported = m['reported_by_me'] == true;
    final parentName = str(m['parent_user_name']);

    return Container(
      margin: EdgeInsets.only(
        left: isReply ? 28 : 0,
        top: 5,
        bottom: 5,
      ),
      decoration: isReply
          ? BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: blue.withValues(alpha: 0.4),
                  width: 2.5,
                ),
              ),
            )
          : null,
      padding: EdgeInsets.only(left: isReply ? 10 : 0),
      child: Card(
        margin: EdgeInsets.zero,
        color: !isApproved
            ? Colors.orange.withValues(alpha: 0.08)
            : cardOf(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: isRedaksi
                        ? blue.withValues(alpha: 0.18)
                        : null,
                    child: Icon(
                      isRedaksi
                          ? Icons.verified_user_outlined
                          : Icons.person_outline,
                      size: 18,
                      color: isRedaksi ? blue : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          str(m['name']),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (isRedaksi) const RedaksiBadge(),
                        if (!isApproved)
                          const StatusPill(
                            'MENUNGGU MODERASI',
                            Colors.orange,
                            icon: Icons.hourglass_top,
                          ),
                      ],
                    ),
                  ),
                  Text(
                    str(m['created_at']).split(' ').first,
                    style: TextStyle(fontSize: 11, color: mutedOf(context)),
                  ),
                ],
              ),
              if (parentName.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '↪ Membalas @$parentName',
                  style: const TextStyle(
                    fontSize: 12,
                    color: blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(str(m['comment']), style: const TextStyle(height: 1.45)),
              if (api.admin && str(m['flag_reason']).isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          str(m['flag_reason']),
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
              const SizedBox(height: 4),
              Row(
                children: [
                  if (isApproved)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: busy
                          ? null
                          : () async {
                              if (!await _ensureLoggedIn()) return;
                              setState(() => replyingTo = m);
                              commentFocus.requestFocus();
                            },
                      icon: const Icon(Icons.reply, size: 16),
                      label: const Text('Balas', style: TextStyle(fontSize: 12)),
                    ),
                  if (api.admin && !isApproved)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: Colors.green,
                      ),
                      onPressed: busy
                          ? null
                          : () => action('PUT', 'moderation', id: id),
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text(
                        'Setujui',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  const Spacer(),
                  if (canReport)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: alreadyReported
                          ? 'Sudah dilaporkan'
                          : 'Laporkan komentar',
                      icon: Icon(
                        alreadyReported ? Icons.flag : Icons.flag_outlined,
                        size: 18,
                        color: alreadyReported ? Colors.orange : mutedOf(context),
                      ),
                      onPressed: busy || alreadyReported
                          ? null
                          : () => _reportComment(m),
                    ),
                  if (canDelete)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Hapus komentar',
                      icon: const Icon(Icons.delete_outline, size: 19),
                      onPressed: busy
                          ? null
                          : () async {
                              if (await confirm(
                                    context,
                                    'Hapus komentar?',
                                    'Komentar beserta balasannya akan dihapus.',
                                  ) &&
                                  mounted) {
                                await action('DELETE', 'comments', id: id);
                              }
                            },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('NewsHub.'),
      actions: [
        IconButton(
          tooltip: 'Tampilan & Ukuran Teks',
          onPressed: () => showDisplaySettings(context),
          icon: const Icon(Icons.tune),
        ),
      ],
    ),
    body: FutureBuilder<List<dynamic>>(
      future: future,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.hasError) return LoadError(s.error!, () => setState(reload));
        final a = s.data![0] as Json;
        final comments = s.data![1] as List<Json>;
        final threads = _buildThreads(comments);
        final reaction = str(a['my_reaction']);
        final saved = a['bookmarked'] == true;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ArticleBody(a),
            if (api.admin)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.thumb_up_alt_outlined, size: 16),
                    label: Text('${a['likes']} Like'),
                  ),
                  Chip(
                    avatar: const Icon(Icons.thumb_down_alt_outlined, size: 16),
                    label: Text('${a['dislikes']} Dislike'),
                  ),
                  Chip(
                    avatar: const Icon(Icons.visibility_outlined, size: 16),
                    label: Text('${number(a['views'])} Dibaca'),
                  ),
                ],
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    label: Text('${a['likes']} Like'),
                    avatar: const Icon(Icons.thumb_up_alt_outlined, size: 18),
                    selected: reaction == 'like',
                    onSelected: busy
                        ? null
                        : (_) => action(
                            'PUT',
                            'reactions',
                            body: {
                              'reaction_type': reaction == 'like'
                                  ? 'none'
                                  : 'like',
                            },
                            memberOnly: true,
                          ),
                  ),
                  FilterChip(
                    label: Text('${a['dislikes']} Dislike'),
                    avatar: const Icon(Icons.thumb_down_alt_outlined, size: 18),
                    selected: reaction == 'dislike',
                    onSelected: busy
                        ? null
                        : (_) => action(
                            'PUT',
                            'reactions',
                            body: {
                              'reaction_type': reaction == 'dislike'
                                  ? 'none'
                                  : 'dislike',
                            },
                            memberOnly: true,
                          ),
                  ),
                  ActionChip(
                    avatar: Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border,
                    ),
                    label: Text(saved ? 'Tersimpan' : 'Simpan'),
                    onPressed: busy
                        ? null
                        : () => action(
                            saved ? 'DELETE' : 'PUT',
                            'bookmarks',
                            memberOnly: true,
                          ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            const Divider(),
            Text(
              'Diskusi (${comments.length})',
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (api.user != null) ...[
              if (api.admin)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Text(
                        'Menanggapi sebagai ',
                        style: TextStyle(fontSize: 13),
                      ),
                      RedaksiBadge(),
                    ],
                  ),
                ),
              if (replyingTo != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: blue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.reply, size: 18, color: blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Membalas @${replyingTo!['name']}: "${str(replyingTo!['comment'])}"',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => replyingTo = null),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
              TextField(
                controller: comment,
                focusNode: commentFocus,
                maxLength: 1000,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: replyingTo != null
                      ? 'Tulis balasan untuk @${replyingTo!['name']}...'
                      : api.admin
                      ? 'Tulis tanggapan resmi Redaksi...'
                      : 'Tulis komentar Anda...',
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () {
                          if (comment.text.trim().isEmpty) {
                            notice(context, 'Komentar tidak boleh kosong');
                            return;
                          }
                          action(
                            'POST',
                            'comments',
                            body: {
                              'comment': comment.text,
                              if (replyingTo != null)
                                'parent_id': number(replyingTo!['id']),
                            },
                          );
                        },
                  icon: const Icon(Icons.send),
                  label: Text(replyingTo != null ? 'Kirim Balasan' : 'Kirim'),
                ),
              ),
            ] else
              OutlinedButton.icon(
                onPressed: busy ? null : () => _ensureLoggedIn(),
                icon: const Icon(Icons.login),
                label: const Text('Masuk untuk berkomentar'),
              ),
            const SizedBox(height: 10),
            if (threads.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada komentar. Jadilah yang pertama!'),
              ),
            ...threads.map(
              (item) => _commentTile(item.data, isReply: item.isReply),
            ),
          ],
        );
      },
    ),
  );
}
