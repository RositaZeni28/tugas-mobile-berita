import 'package:flutter/material.dart';

import 'api.dart';
import 'ui.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      pass = TextEditingController(),
      confirmPass = TextEditingController();
  bool register = false, busy = false, hidden = true, hiddenConfirm = true;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pass.dispose();
    confirmPass.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      if (register) {
        await api.register(name.text.trim(), email.text.trim(), pass.text);
        if (!mounted) return;
        setState(() {
          register = false;
          pass.clear();
          confirmPass.clear();
        });
        notice(context, 'Akun berhasil dibuat. Silakan masuk.');
      } else {
        await api.login(email.text.trim(), pass.text);
        if (!mounted) return;
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: const LinearGradient(
                        colors: [ink, blue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Icon(
                              Icons.newspaper_rounded,
                              size: 44,
                              color: Colors.white,
                            ),
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(
                                child: Image.network(
                                  'https://awscdn.detik.net.id/detikcomasset/logo/detikcom.png',
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Icon(
                                      Icons.public,
                                      size: 24,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),
                        const Text(
                          'NewsHub.',
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -1.5,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Baca lebih luas. Ceritakan lebih banyak.',
                          style: TextStyle(color: Colors.white70, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    register ? 'Buat akun baru' : 'Selamat datang',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    register ? 'Mulai perjalanan Anda sebagai pembaca aktif.' : 'Masuk untuk menemukan berita dan berinteraksi dengan berita.',
                  ),
                  const SizedBox(height: 22),
                  if (register) ...[
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Nama lengkap',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (s) => (s ?? '').trim().length < 2
                          ? 'Masukkan nama lengkap'
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: (s) => !(s ?? '').contains('@')
                        ? 'Masukkan email valid'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pass,
                    obscureText: hidden,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (s) =>
                        (s ?? '').length < 8 ? 'Minimal 8 karakter' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmPass,
                    obscureText: hiddenConfirm,
                    decoration: InputDecoration(
                      labelText: 'Konfirmasi Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => hiddenConfirm = !hiddenConfirm),
                        icon: Icon(
                          hiddenConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (s) {
                      if ((s ?? '').isEmpty) {
                        return 'Masukkan konfirmasi password';
                      }
                      if (s != pass.text) {
                        return 'Password tidak cocok';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(register ? 'Daftar sekarang' : 'Masuk'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            register = !register;
                            form.currentState?.reset();
                          }),
                    child: Text(
                      register
                          ? 'Sudah punya akun? Masuk'
                          : 'Belum punya akun? Daftar',
                    ),
                  ),
                  const SizedBox(height: 12),
                                    Text(
                    'PROYEK PRAKTIKUM  •  FLUTTER + MYSQL',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      color: mutedOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ProfilePage extends StatefulWidget {
  final VoidCallback changed;
  const ProfilePage({super.key, required this.changed});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool busy = false;
  Future<void> logout() async {
    setState(() => busy = true);
    try {
      await api.logout();
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.changed();
      }
    }
  }

  Future<void> edit() async {
    final ctrl = TextEditingController(text: str(api.user?['name']));
    final value = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Edit nama'),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, ctrl.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    // Controller tidak diperlukan setelah dialog ditutup.
    if (value == null || !mounted) return;
    setState(() => busy = true);
    try {
      final r = await api.request('PUT', 'profile', body: {'name': value});
      api.user = Map<String, dynamic>.from(r['data'] as Map);
      if (mounted) notice(context, 'Profil diperbarui');
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 38,
                child: Icon(Icons.person, size: 38),
              ),
              const SizedBox(height: 16),
              Text(
                str(api.user?['name']),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(str(api.user?['email'])),
              const SizedBox(height: 10),
              Chip(label: Text(api.role.toUpperCase())),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: busy ? null : edit,
        icon: const Icon(Icons.edit),
        label: const Text('Edit nama'),
      ),
      FilledButton.tonalIcon(
        onPressed: busy ? null : logout,
        icon: const Icon(Icons.logout),
        label: const Text('Keluar'),
      ),
    ],
  );
}
