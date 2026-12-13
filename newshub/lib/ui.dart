import 'package:flutter/material.dart';

import 'api.dart';

const ink = Color(0xFF14213D);
const blue = Color.fromARGB(255, 235, 37, 192);
const paper = Color(0xFFF1F5F9);
final newsTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: blue),
  scaffoldBackgroundColor: paper,
  appBarTheme: const AppBarTheme(backgroundColor: paper, foregroundColor: ink),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
  ),
);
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
    color: Colors.white,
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
                  info(),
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
                  Expanded(child: info()),
                ],
              ),
      ),
    ),
  );
  Widget info() => Column(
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
          color: ink,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        '${article['author']} • ${str(article['created_at']).split(' ').first}',
        style: const TextStyle(fontSize: 11, color: Colors.black54),
      ),
      const SizedBox(height: 6),
      Text(
        '👍 ${article['likes']} 💬 ${article['comment_count']}',
        style: const TextStyle(fontSize: 12),
      ),
    ],
  );
}
