import 'package:flutter/material.dart';
import 'api.dart';

/// Pilihan urutan yang tampil di dropdown.
const sortOptions = [
  'Terbaru',
  'Terlama',
  'Paling banyak dibaca',
  'Paling disukai',
  'Paling dikomentari',
  'Judul A-Z',
];

/// Pembanding dasar: berita terbaru di depan. Jika tanggal sama, ID lebih besar di depan.
int _newestFirst(Json a, Json b) {
  final d = str(b['created_at']).compareTo(str(a['created_at']));
  return d != 0 ? d : number(b['id']).compareTo(number(a['id']));
}

/// Mengembalikan salinan daftar berita yang sudah diurutkan sesuai [sort].
List<Json> sortArticles(List<Json> list, String sort) {
  final out = List<Json>.from(list);
  switch (sort) {
    case 'Terlama':
      out.sort((a, b) => _newestFirst(b, a));
    case 'Paling banyak dibaca':
      out.sort((a, b) {
        final c = number(b['views']).compareTo(number(a['views']));
        return c != 0 ? c : _newestFirst(a, b);
      });
    case 'Paling disukai':
      out.sort((a, b) {
        final c = number(b['likes']).compareTo(number(a['likes']));
        return c != 0 ? c : _newestFirst(a, b);
      });
    case 'Paling dikomentari':
      out.sort((a, b) {
        final c = number(
          b['comment_count'],
        ).compareTo(number(a['comment_count']));
        return c != 0 ? c : _newestFirst(a, b);
      });
    case 'Judul A-Z':
      out.sort(
        (a, b) => str(
          a['title'],
        ).toLowerCase().compareTo(str(b['title']).toLowerCase()),
      );
    default:
      out.sort((a, b) {
        final ha = a['is_headline'] == true || number(a['is_headline']) == 1
            ? 1
            : 0;
        final hb = b['is_headline'] == true || number(b['is_headline']) == 1
            ? 1
            : 0;
        if (ha != hb) return hb.compareTo(ha);
        return _newestFirst(a, b);
      });
  }
  return out;
}

/// Widget dropdown "Urutkan". Dipakai di reader.dart.
class SortDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const SortDropdown({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.sort, size: 20),
      const SizedBox(width: 8),
      const Text('Urutkan:'),
      const SizedBox(width: 8),
      DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          items: sortOptions
              .map((o) => DropdownMenuItem(value: o, child: Text(o)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    ],
  );
}
