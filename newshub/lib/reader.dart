import 'package:flutter/material.dart';
import 'api.dart';
import 'settings.dart';
import 'sorting.dart';
import 'ui.dart';

typedef OpenArticle = Future<void> Function(BuildContext context, int id);

class ReaderPage extends StatefulWidget {
  final OpenArticle openArticle;
  final bool explore, saved;
  const ReaderPage({
    super.key,
    required this.openArticle,
    this.explore = false,
    this.saved = false,
  });
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late Future<List<List<Json>>> future;
  String search = '', category = 'Semua', sort = 'Terbaru';

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = Future.wait([
      api.list(widget.saved ? 'bookmarks' : 'articles'),
      api.list('categories'),
    ]);
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<List<Json>>>(
    future: future,
    builder: (c, s) {
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.hasError) return LoadError(s.error!, () => setState(reload));
      final all = s.data![0], cats = s.data![1];
      final names = ['Semua', ...cats.map((e) => str(e['name']))];
      final chosen = names.contains(category) ? category : 'Semua';
      final rows = sortArticles(
        all
            .where(
              (a) =>
                  (chosen == 'Semua' || a['category'] == chosen) &&
                  ('${a['title']} ${a['content']}'.toLowerCase().contains(
                    search.toLowerCase(),
                  )),
            )
            .toList(),
        sort,
      );
      final topIsHeadline =
          rows.isNotEmpty &&
          (rows.first['is_headline'] == true ||
              number(rows.first['is_headline']) == 1);

      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
          children: [
            Text(
              widget.saved
                  ? 'Koleksi Anda'
                  : widget.explore
                  ? 'Eksplorasi berita'
                  : 'Wawasan hari ini',
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w900,
                color: inkOf(context),
              ),
            ),
            Text(
              widget.saved
                  ? 'Baca kembali berita pilihan Anda.'
                  : 'Temukan perspektif baru setiap hari.',
            ),
            const SizedBox(height: 18),
            TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: const InputDecoration(
                hintText: 'Cari berita...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: names
                    .map(
                      (n) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(n),
                          selected: chosen == n,
                          onSelected: (_) => setState(() => category = n),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            SortDropdown(
              value: sort,
              onChanged: (v) => setState(() => sort = v),
            ),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: Text('Tidak ada berita.')),
              ),
            if (rows.isNotEmpty && !widget.explore && !widget.saved) ...[
              Text(
                topIsHeadline ? 'HEADLINE UTAMA • TOP STORY' : 'TOP STORY',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.8,
                  color: blue,
                ),
              ),
              const SizedBox(height: 4),
              NewsCard(rows.first, () => open(rows.first), featured: true),
              const SizedBox(height: 18),
              const Text(
                'Berita lainnya',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
            ],
            ...rows
                .skip(
                  rows.isNotEmpty && !widget.explore && !widget.saved ? 1 : 0,
                )
                .map((a) => NewsCard(a, () => open(a))),
          ],
        ),
      );
    },
  );

  Future<void> open(Json a) async {
    await widget.openArticle(context, number(a['id']));
    if (mounted) await refresh();
  }
}

class BasicDetail extends StatefulWidget {
  final int id;
  const BasicDetail(this.id, {super.key});
  @override
  State<BasicDetail> createState() => _BasicDetailState();
}

class _BasicDetailState extends State<BasicDetail> {
  late Future<List<dynamic>> future;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = Future.wait([
      api.detail(widget.id),
      api.list('comments', id: widget.id),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail berita')),
    body: FutureBuilder<List<dynamic>>(
      future: future,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.hasError) return LoadError(s.error!, () => setState(reload));
        final a = s.data![0] as Json;
        final comments = s.data![1] as List<Json>;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ArticleBody(a),
            const Divider(),
            Text(
              'Komentar (${comments.length})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            if (comments.isEmpty) const Text('Belum ada komentar.'),
            ...comments.map(
              (m) => ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(str(m['name'])),
                    if (str(m['user_role']) == 'admin') const RedaksiBadge(),
                  ],
                ),
                subtitle: Text(str(m['comment'])),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class ArticleBody extends StatelessWidget {
  final Json a;
  const ArticleBody(this.a, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) {
      final scale = settings.fontScale;
      final imgs = imageList(a);
      final mins = readingMinutes(str(a['content']));
      final isDraft = str(a['status']) == 'draft';
      final isHeadline =
          a['is_headline'] == true || number(a['is_headline']) == 1;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                str(a['category']).toUpperCase(),
                style: const TextStyle(
                  color: blue,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              if (isHeadline)
                const StatusPill('HEADLINE', Colors.amber, icon: Icons.star),
              if (isDraft)
                const StatusPill(
                  'DRAFT',
                  Colors.orange,
                  icon: Icons.edit_note_outlined,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            str(a['title']),
            style: TextStyle(
              fontSize: 30 * scale,
              fontWeight: FontWeight.w900,
              color: inkOf(context),
              height: 1.18,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                '${a['author']} • ${a['created_at']}',
                style: TextStyle(color: mutedOf(context), fontSize: 13),
              ),
              Text(
                '👁️ ${number(a['views'])} dibaca • ⏱️ $mins menit baca',
                style: TextStyle(
                  color: mutedOf(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          NewsSlideshow(imgs, height: 245),
          const SizedBox(height: 20),
          Text(
            str(a['content']),
            style: TextStyle(fontSize: 17 * scale, height: 1.72),
          ),
          const SizedBox(height: 22),
        ],
      );
    },
  );
}
