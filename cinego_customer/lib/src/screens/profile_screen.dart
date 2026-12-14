import 'package:flutter/material.dart';

import '../scope.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileForm = GlobalKey<FormState>();
  final _pwForm = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _oldPw = TextEditingController();
  final _newPw = TextEditingController();
  final _server = TextEditingController();
  int? _loadedUserId;
  bool _serverInitialized = false;
  bool _testingServer = false;
  bool? _serverReachable;
  String? _serverMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serverInitialized) {
      _server.text = StoreScope.read(context).apiBaseUrl;
      _serverInitialized = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _oldPw.dispose();
    _newPw.dispose();
    _server.dispose();
    super.dispose();
  }

  void _syncUser() {
    final user = StoreScope.read(context).currentUser;
    if (user == null) {
      _loadedUserId = null;
      return;
    }
    if (_loadedUserId == user.id) return;
    _loadedUserId = user.id;
    _name.text = user.name;
    _email.text = user.email;
    _phone.text = user.phone;
  }

  void _saveServer({bool showMessage = true}) {
    final value = _server.text.trim();
    if (value.isEmpty) {
      if (showMessage) {
        showAppSnack(context, 'Alamat server wajib diisi.', error: true);
      }
      return;
    }
    StoreScope.read(context).setApiBaseUrl(value);
    _server.text = StoreScope.read(context).apiBaseUrl;
    if (showMessage) {
      showAppSnack(context, 'Alamat server disimpan.', success: true);
    }
  }

  Future<void> _testServer() async {
    _saveServer(showMessage: false);
    setState(() {
      _testingServer = true;
      _serverReachable = null;
      _serverMessage = 'Menghubungkan ke server...';
    });
    final store = StoreScope.read(context);
    var reachable = await store.testApiConnection();
    if (!reachable) {
      // The IP may have changed since the last session. Try to find the admin
      // phone automatically before reporting a failure.
      final discovered = await store.autoDiscoverServer(scanSubnet: true);
      if (discovered != null) {
        _server.text = discovered;
        reachable = await store.testApiConnection();
      }
    }
    final resent = reachable ? await store.syncAllTickets() : 0;
    final syncedCustomers = reachable ? await store.syncAllCustomers() : 0;
    if (reachable) await store.refreshMovies(force: true);
    if (!mounted) return;
    setState(() {
      _testingServer = false;
      _serverReachable = reachable;
      _serverMessage = reachable
          ? 'Terhubung. $resent tiket dan $syncedCustomers pelanggan lokal '
                'dikirim ulang ke aplikasi admin.'
          : 'Tidak terhubung. Pastikan aplikasi admin berjalan dan alamat server benar.';
    });
  }

  Future<void> _autoDiscover() async {
    setState(() {
      _testingServer = true;
      _serverReachable = null;
      _serverMessage = 'Mencari aplikasi admin di Wi-Fi yang sama...';
    });
    final store = StoreScope.read(context);
    final found = await store.autoDiscoverServer(scanSubnet: true);
    if (!mounted) return;
    if (found == null) {
      setState(() {
        _testingServer = false;
        _serverReachable = false;
        _serverMessage =
            'Aplikasi admin tidak ditemukan. Pastikan kedua HP terhubung ke '
            'Wi-Fi yang sama dan aplikasi admin sedang dibuka.';
      });
      return;
    }

    _server.text = found;
    final reachable = await store.testApiConnection();
    final resent = reachable ? await store.syncAllTickets() : 0;
    final syncedCustomers = reachable ? await store.syncAllCustomers() : 0;
    if (reachable) await store.refreshMovies(force: true);
    if (!mounted) return;
    setState(() {
      _testingServer = false;
      _serverReachable = reachable;
      _serverMessage = reachable
          ? 'Server ditemukan di $found. $resent tiket dan $syncedCustomers '
                'pelanggan lokal dikirim ulang ke aplikasi admin.'
          : 'Server ditemukan di $found tetapi belum merespons.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.currentUser;

    if (user == null) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: AppCard(
            child: EmptyState(
              icon: Icons.person_outline_rounded,
              title: 'Anda belum login',
              message:
                  'Login untuk mengelola profil, mengubah kata sandi, dan melihat e-ticket.',
              action: FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AuthScreen())),
                child: const Text('Login / Daftar'),
              ),
            ),
          ),
        ),
      );
    }

    _syncUser();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kelola Akun',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  StoreScope.read(context).logout();
                  showAppSnack(context, 'Anda telah logout.');
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Logout'),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.brand,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'C',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                      Text(
                        user.phone,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Form(
              key: _profileForm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ubah Data Profil',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Nama Lengkap',
                    controller: _name,
                    icon: Icons.person_outline_rounded,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Email',
                    controller: _email,
                    icon: Icons.alternate_email_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textCapitalization: TextCapitalization.none,
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (value.isEmpty) return 'Email wajib diisi';
                      if (!RegExp(
                        r'^[\w.+-]+@[\w-]+\.[\w.-]+$',
                      ).hasMatch(value)) {
                        return 'Format email tidak valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Nomor HP',
                    controller: _phone,
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textCapitalization: TextCapitalization.none,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nomor HP wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      if (!(_profileForm.currentState?.validate() ?? false)) {
                        return;
                      }
                      final err = StoreScope.read(context).updateProfile(
                        name: _name.text,
                        email: _email.text,
                        phone: _phone.text,
                      );
                      if (err != null) {
                        showAppSnack(context, err, error: true);
                      } else {
                        showAppSnack(
                          context,
                          'Profil berhasil diperbarui.',
                          success: true,
                        );
                      }
                    },
                    child: const Text('Simpan Perubahan'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Form(
              key: _pwForm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ubah Kata Sandi',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Kata Sandi Lama',
                    controller: _oldPw,
                    icon: Icons.lock_outline_rounded,
                    obscureText: true,
                    textCapitalization: TextCapitalization.none,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Kata Sandi Baru',
                    controller: _newPw,
                    icon: Icons.lock_reset_rounded,
                    obscureText: true,
                    textCapitalization: TextCapitalization.none,
                    validator: (v) {
                      if ((v ?? '').isEmpty) return 'Wajib diisi';
                      if (v!.length < 6) return 'Minimal 6 karakter';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: () {
                      if (!(_pwForm.currentState?.validate() ?? false)) return;
                      final err = StoreScope.read(context).updatePassword(
                        oldPassword: _oldPw.text,
                        newPassword: _newPw.text,
                      );
                      if (err != null) {
                        showAppSnack(context, err, error: true);
                      } else {
                        _oldPw.clear();
                        _newPw.clear();
                        showAppSnack(
                          context,
                          'Kata sandi berhasil diubah.',
                          success: true,
                        );
                      }
                    },
                    child: const Text('Perbarui Kata Sandi'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.brandSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.sync_rounded,
                        size: 18,
                        color: AppColors.brand,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Koneksi Server Admin',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Agar status tiket langsung tervalidasi setelah discan admin.',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Alamat Server',
                  controller: _server,
                  hint: 'cth: http://192.168.1.10:8080',
                  icon: Icons.dns_outlined,
                  keyboardType: TextInputType.url,
                  textCapitalization: TextCapitalization.none,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Buka menu Validasi E-Ticket di aplikasi admin, lalu salin alamat IP yang tampil. '
                  'Untuk dua HP fisik, pakai alamat IP HP admin, bukan localhost / 10.0.2.2. '
                  'Tes Koneksi juga akan mengirim ulang tiket lama ke admin.',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.faint,
                    height: 1.55,
                  ),
                ),
                if (_serverMessage != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _serverReachable == true
                            ? Icons.check_circle_rounded
                            : _serverReachable == false
                            ? Icons.error_outline_rounded
                            : Icons.sync_rounded,
                        size: 15,
                        color: _serverReachable == true
                            ? AppColors.success
                            : _serverReachable == false
                            ? AppColors.danger
                            : AppColors.muted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _serverMessage!,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: _serverReachable == true
                                ? AppColors.success
                                : _serverReachable == false
                                ? AppColors.danger
                                : AppColors.muted,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: _testingServer ? null : () => _saveServer(),
                        child: const Text('Simpan'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _testingServer ? null : _testServer,
                        child: _testingServer
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Tes Koneksi'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: _testingServer ? null : _autoDiscover,
                  icon: const Icon(Icons.wifi_find_rounded, size: 17),
                  label: const Text('Cari Server Otomatis'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
