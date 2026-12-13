import 'package:flutter/material.dart';

import 'api.dart';
import 'ui.dart';
import 'reader.dart';
import 'auth.dart';

void main() => runApp(const NewsHub());

class NewsHub extends StatelessWidget {
  const NewsHub({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'NewsHub',
    theme: newsTheme,
    home: const Hub(),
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
    await Navigator.push(c, MaterialPageRoute(builder: (_) => BasicDetail(id)));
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
      add(
        const Center(
          child: Text('Login Admin berhasil. Dashboard dibuat pada Modul 05.'),
        ),
        Icons.dashboard_outlined,
        'Dashboard',
      );
      add(ProfilePage(changed: changed), Icons.person_outline, 'Profil');
    } else {
      add(ReaderPage(openArticle: openArticle), Icons.home_outlined, 'Beranda');
      add(
        ReaderPage(openArticle: openArticle, explore: true),
        Icons.explore_outlined,
        'Eksplorasi',
      );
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
        actions: const [
          Padding(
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
