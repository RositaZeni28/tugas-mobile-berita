import 'package:flutter/material.dart';

import 'api.dart';
import 'settings.dart';

const ink = Color(0xFF14213D);
const blue = Color.fromARGB(255, 235, 37, 192);
const paper = Color(0xFFF1F5F9);
const _darkBg = Color(0xFF0F172A);
const _darkCard = Color(0xFF1E293B);

/// Membuat tema terang atau gelap dari satu fungsi yang sama.
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final bg = dark ? _darkBg : paper;
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: brightness),
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: dark ? Colors.white : ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? _darkCard : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
    ),
  );
}

/// Mengecek apakah tema yang sedang aktif adalah mode gelap.
bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// Warna teks utama: navy di mode terang, putih kebiruan di mode gelap.
Color inkOf(BuildContext c) => isDark(c) ? const Color(0xFFF8FAFC) : ink;

/// Warna teks sekunder (tanggal, penulis, catatan kecil).
Color mutedOf(BuildContext c) =>
    isDark(c) ? const Color(0xFF94A3B8) : Colors.black54;

/// Warna latar kartu berita.
Color cardOf(BuildContext c) => isDark(c) ? _darkCard : Colors.white;

void notice(BuildContext c, Object x) => ScaffoldMessenger.of(
  c,
).showSnackBar(SnackBar(content: Text('$x'.replaceFirst('Exception: ', ''))));

Future<bool> confirm(
  BuildContext c,
  String title,
  String text, {
  String actionLabel = 'Hapus',
}) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    ) ??
    false;

/// Panel pengaturan tampilan (mode tema & ukuran font artikel).
Future<void> showDisplaySettings(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tampilan & Bacaan',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Mode Tema',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('Terang'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('Gelap'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined),
                        label: Text('Sistem'),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (s) => settings.setThemeMode(s.first),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Ukuran Teks Artikel',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'small',
                        icon: Icon(Icons.text_decrease),
                        label: Text('Kecil'),
                      ),
                      ButtonSegment(
                        value: 'normal',
                        icon: Icon(Icons.text_fields),
                        label: Text('Normal'),
                      ),
                      ButtonSegment(
                        value: 'large',
                        icon: Icon(Icons.text_increase),
                        label: Text('Besar'),
                      ),
                    ],
                    selected: {settings.fontSize},
                    onSelectionChanged: (s) => settings.setFontSize(s.first),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cardOf(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Contoh ukuran teks isi berita saat Anda membaca artikel di NewsHub.',
                    style: TextStyle(
                      fontSize: 16 * settings.fontScale,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

/// Badge resmi untuk komentar atau balasan dari Admin/Redaksi.
class RedaksiBadge extends StatelessWidget {
  const RedaksiBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: blue.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: blue.withValues(alpha: 0.5)),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified, size: 13, color: blue),
        SizedBox(width: 4),
        Text(
          'REDAKSI',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: blue,
            letterSpacing: 0.6,
          ),
        ),
      ],
    ),
  );
}

/// Badge status serbaguna (DRAFT, HEADLINE, FLAGGED, dll).
class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const StatusPill(this.text, this.color, {super.key, this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.45)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: 0.5,
          ),
        ),
      ],
    ),
  );
}

class NewsImage extends StatelessWidget {
  final String url;
  final double height;
  const NewsImage(this.url, {super.key, this.height = 180});
  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      height: height,
      color: ink,
      child: const Center(
        child: Icon(Icons.newspaper_rounded, color: Colors.white70, size: 42),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: url.isEmpty
          ? placeholder()
          : Image.network(
              url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder(),
            ),
    );
  }
}

/// Widget slideshow/carousel untuk berita dengan banyak gambar (> 1 gambar).
class NewsSlideshow extends StatefulWidget {
  final List<String> images;
  final double height;
  const NewsSlideshow(this.images, {super.key, this.height = 240});

  @override
  State<NewsSlideshow> createState() => _NewsSlideshowState();
}

class _NewsSlideshowState extends State<NewsSlideshow> {
  final PageController _ctrl = PageController();
  int _index = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    _ctrl.animateToPage(
      page,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _openFullScreen(int initialIndex) {
    if (widget.images.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _FullscreenGallery(images: widget.images, initial: initialIndex),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imgs = widget.images;
    if (imgs.length <= 1) {
      final single = imgs.isEmpty ? '' : imgs.first;
      return GestureDetector(
        onTap: single.isEmpty ? null : () => _openFullScreen(0),
        child: NewsImage(single, height: widget.height),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _ctrl,
                  itemCount: imgs.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _openFullScreen(i),
                    child: Image.network(
                      imgs[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (_, _, _) => Container(
                        color: ink,
                        child: const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white70,
                            size: 42,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Indikator urutan foto di sudut kanan atas
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${_index + 1} / ${imgs.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Tombol navigasi kiri
                if (_index > 0)
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _goTo(_index - 1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ),
                  ),
                // Tombol navigasi kanan
                if (_index < imgs.length - 1)
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _goTo(_index + 1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            imgs.length,
            (i) => GestureDetector(
              onTap: () => _goTo(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 7,
                width: _index == i ? 22 : 7,
                decoration: BoxDecoration(
                  color: _index == i
                      ? blue
                      : mutedOf(context).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FullscreenGallery extends StatefulWidget {
  final List<String> images;
  final int initial;
  const _FullscreenGallery({required this.images, required this.initial});

  @override
  State<_FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<_FullscreenGallery> {
  late final PageController _ctrl = PageController(
    initialPage: widget.initial,
  );
  late int _index = widget.initial;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text('Foto ${_index + 1} dari ${widget.images.length}'),
    ),
    body: PageView.builder(
      controller: _ctrl,
      itemCount: widget.images.length,
      onPageChanged: (i) => setState(() => _index = i),
      itemBuilder: (_, i) => InteractiveViewer(
        minScale: 0.8,
        maxScale: 4.0,
        child: Center(
          child: Image.network(
            widget.images[i],
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 56,
            ),
          ),
        ),
      ),
    ),
  );
}

class LoadError extends StatelessWidget {
  final Object error;
  final VoidCallback retry;
  const LoadError(this.error, this.retry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 42),
          const SizedBox(height: 12),
          Text('$error', textAlign: TextAlign.center),
          TextButton(onPressed: retry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}

class NewsCard extends StatelessWidget {
  final Json article;
  final VoidCallback onTap;
  final bool featured;
  const NewsCard(this.article, this.onTap, {super.key, this.featured = false});

  Widget _thumbnail(double height) {
    final imgs = imageList(article);
    final cover = imgs.isEmpty ? str(article['image_url']) : imgs.first;
    return Stack(
      children: [
        NewsImage(cover, height: height),
        if (imgs.length > 1)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.collections_outlined,
                    size: 12,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${imgs.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    color: cardOf(context),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: featured
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _thumbnail(210),
                  const SizedBox(height: 12),
                  info(context),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 105, child: _thumbnail(104)),
                  const SizedBox(width: 12),
                  Expanded(child: info(context)),
                ],
              ),
      ),
    ),
  );

  Widget info(BuildContext context) {
    final isHeadline =
        article['is_headline'] == true || number(article['is_headline']) == 1;
    final mins = readingMinutes(str(article['content']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              str(article['category']).toUpperCase(),
              style: const TextStyle(
                color: blue,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            if (isHeadline)
              const StatusPill('HEADLINE', Colors.amber, icon: Icons.star),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          str(article['title']),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: featured ? 23 : 16,
            fontWeight: FontWeight.w800,
            color: inkOf(context),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${article['author']} • ${str(article['created_at']).split(' ').first} • $mins mnt baca',
          style: TextStyle(fontSize: 11, color: mutedOf(context)),
        ),
        const SizedBox(height: 6),
        Text(
          '👁️ ${number(article['views'])}   👍 ${article['likes']}   💬 ${article['comment_count']}',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}
