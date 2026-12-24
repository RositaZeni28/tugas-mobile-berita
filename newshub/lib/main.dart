import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'reader.dart';
import 'auth.dart';
import 'admin.dart';
import 'member.dart';
import 'settings.dart';

Future<void> main() async {
  // Wajib dipanggil sebelum kode yang memakai plugin (SharedPreferences).
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([settings.load(), api.restoreSession()]);
  runApp(const NewsHub());
}

class NewsHub extends StatelessWidget {
  const NewsHub({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NewsHub',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      home: const Hub(),
    ),
  );
}

class Hub extends StatefulWidget {
  const Hub({super.key});
  @override
  State<Hub> createState() => _HubState();
}

class _HubState extends State<Hub> {
  int tab = 0;

  void changed() {
    if (mounted) setState(() => tab = 0);
  }

  Future<bool> login() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
    if (ok == true) {
      changed();
      return true;
    }
    return false;
  }

  Future<void> openArticle(BuildContext c, int id) async {
    await Navigator.push(
      c,
      MaterialPageRoute(builder: (_) => InteractiveDetail(id, login: login)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[];
    final destinations = <NavigationDestination>[];
    void add(Widget page, IconData icon, String label) {
      pages.add(page);
      destinations.add(NavigationDestination(icon: Icon(icon), label: label));
    }

    if (api.admin) {
      add(const Dashboard(), Icons.dashboard_outlined, 'Dashboard');
      add(
        ManagePage('articles', openArticle: openArticle),
        Icons.newspaper,
        'Berita',
      );
      add(const ManagePage('categories'), Icons.category_outlined, 'Kategori');
      add(
        ManagePage('moderation', openArticle: openArticle),
        Icons.fact_check_outlined,
        'Moderasi',
      );
      add(ProfilePage(changed: changed), Icons.person_outline, 'Profil');
    } else {
      add(ReaderPage(openArticle: openArticle), Icons.home_outlined, 'Beranda');
      add(
        ReaderPage(openArticle: openArticle, explore: true),
        Icons.explore_outlined,
        'Eksplorasi',
      );
      if (api.member) {
        add(
          ReaderPage(openArticle: openArticle, saved: true),
          Icons.bookmark_border,
          'Tersimpan',
        );
      }
      if (api.user != null) {
        add(ProfilePage(changed: changed), Icons.person_outline, 'Profil');
      } else {
        add(
          Center(
            child: FilledButton.icon(
              onPressed: login,
              icon: const Icon(Icons.login),
              label: const Text('Login / Register'),
            ),
          ),
          Icons.login,
          'Masuk',
        );
      }
    }

    final selected = tab < pages.length ? tab : 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'NewsHub.',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 28,
            letterSpacing: -1,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Tampilan & Ukuran Teks',
            onPressed: () => showDisplaySettings(context),
            icon: const Icon(Icons.tune),
          ),
          if (api.admin)
            IconButton(
              tooltip: 'Kelola member',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Member')),
                    body: const ManagePage('members'),
                  ),
                ),
              ),
              icon: const Icon(Icons.people_outline),
            ),
          const Padding(
            padding: EdgeInsets.only(right: 18),
            child: Icon(Icons.newspaper_outlined),
          ),
        ],
      ),
      body: KeyedSubtree(
        key: ValueKey('${api.role}-$selected'),
        child: pages[selected],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: destinations,
      ),
    );
  }
}
