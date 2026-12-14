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

Future<bool> confirm(BuildContext c, String title, String text) async =>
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    ) ??
    false;

/// Panel pengaturan tampilan (bagian mode saja untuk tahap ini).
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
                  'Tampilan',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 18),
                const Text('Mode', style: TextStyle(fontWeight: FontWeight.w600)),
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
              ],
            ),
          ),
        ),
      ),
    );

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
              errorBuilder: (_, __, ___) => placeholder(),
            ),
    );
  }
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
                  NewsImage(str(article['image_url']), height: 210),
                  const SizedBox(height: 12),
                  info(context),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 105,
                    child: NewsImage(str(article['image_url']), height: 104),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: info(context)),
                ],
              ),
      ),
    ),
  );

  Widget info(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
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
        '${article['author']} • ${str(article['created_at']).split(' ').first}',
        style: TextStyle(fontSize: 11, color: mutedOf(context)),
      ),
      const SizedBox(height: 6),
      Text(
        '👍 ${article['likes']} 💬 ${article['comment_count']}',
        style: const TextStyle(fontSize: 12),
      ),
    ],
  );
}