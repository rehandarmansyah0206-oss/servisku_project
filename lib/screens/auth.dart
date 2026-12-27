import 'package:flutter/material.dart';

import '../db.dart';
import '../theme.dart';
import '../utils.dart';
import 'home.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _login = true;
  bool _hide = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _busy = true);
    String? err;
    try {
      if (_login) {
        final ok = await DB.I.login(_email.text.trim(), _pass.text);
        if (!ok) err = 'Email atau kata sandi salah';
      } else {
        err = await DB.I.register(_name.text.trim(), _email.text.trim(), _pass.text);
      }
    } catch (e) {
      err = 'Terjadi kesalahan: $e';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 36, 24, 36),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [C.navy, C.navy2], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
              ),
              child: const Column(
                children: [
                  AppLogo(size: 72),
                  SizedBox(height: 14),
                  Text('ServisKu', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                  SizedBox(height: 4),
                  Text('Solusi Mudah Kelola Bengkel', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _key,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_login ? 'Selamat Datang' : 'Buat Akun Baru',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.navy)),
                    const SizedBox(height: 4),
                    Text(_login ? 'Masuk untuk mengelola bengkel Anda' : 'Daftar untuk mulai mencatat servis',
                        style: const TextStyle(color: C.muted)),
                    const SizedBox(height: 22),
                    if (!_login) ...[
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Nama lengkap', prefixIcon: Icon(Icons.person_outline_rounded)),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return 'Email wajib diisi';
                        if (!t.contains('@') || !t.contains('.')) return 'Format email tidak valid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
                    ),
                    if (!_login) ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass2,
                        obscureText: _hide,
                        decoration: const InputDecoration(labelText: 'Ulangi kata sandi', prefixIcon: Icon(Icons.lock_reset_rounded)),
                        validator: (v) => v != _pass.text ? 'Kata sandi tidak sama' : null,
                      ),
                    ],
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: _login ? 'Masuk' : 'Daftar',
                      icon: _login ? Icons.login_rounded : Icons.person_add_alt_1_rounded,
                      loading: _busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_login ? 'Belum punya akun?' : 'Sudah punya akun?', style: const TextStyle(color: C.muted)),
                        TextButton(
                          onPressed: () => setState(() => _login = !_login),
                          child: Text(_login ? 'Daftar' : 'Masuk',
                              style: const TextStyle(color: C.orange, fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
