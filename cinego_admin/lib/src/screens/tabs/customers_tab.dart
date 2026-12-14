import 'package:flutter/material.dart';

import '../../format.dart';
import '../../models.dart';
import '../../scope.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';

class CustomersTab extends StatefulWidget {
  const CustomersTab({super.key});

  @override
  State<CustomersTab> createState() => _CustomersTabState();
}

class _CustomersTabState extends State<CustomersTab> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Customer> _filtered(List<Customer> customers) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return customers;
    return customers
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.email.toLowerCase().contains(q) ||
              c.phone.contains(q),
        )
        .toList();
  }

  Future<void> _openForm([Customer? customer]) async {
    final saved = await showAppForm<bool>(
      context,
      title: customer == null ? 'Tambah Pelanggan' : 'Ubah Data Pelanggan',
      subtitle: customer == null
          ? 'Buat akun pelanggan baru untuk pembelian tiket.'
          : 'Perbarui informasi akun pelanggan.',
      icon: customer == null
          ? Icons.person_add_alt_1_outlined
          : Icons.edit_outlined,
      builder: (context) => CustomerFormSheet(customer: customer),
    );
    if (saved == true && mounted) {
      showAppSnack(
        context,
        customer == null
            ? 'Pelanggan baru berhasil ditambahkan.'
            : 'Data pelanggan berhasil diperbarui.',
        success: true,
      );
    }
  }

  Future<void> _delete(Customer customer) async {
    final confirmed = await confirmAction(
      context,
      title: 'Hapus pelanggan ini?',
      message:
          'Akun “${customer.name}” akan dihapus dari sistem. Riwayat tiket yang sudah ada tetap tersimpan.',
    );
    if (!confirmed || !mounted) return;
    final deleted = StoreScope.read(context).deleteCustomer(customer.id);
    if (!mounted) return;
    if (!deleted) {
      showAppSnack(
        context,
        'Minimal harus tersisa satu akun pelanggan.',
        error: true,
      );
      return;
    }
    showAppSnack(context, 'Data pelanggan berhasil dihapus.', success: true);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final customers = _filtered(store.customers);
    final compact = isCompact(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(pageGutter(context)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Data Pelanggan',
                subtitle:
                    'Kelola akun pelanggan CineGo beserta informasi kontaknya.',
                icon: Icons.groups_outlined,
                action: FilledButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 17),
                  label: const Text('Tambah Pelanggan'),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SearchField(
                        controller: _searchController,
                        hint: 'Cari nama, email, atau nomor HP...',
                        onChanged: (value) => setState(() => _query = value),
                      ),
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 12),
                    StatusPill(
                      label: '${store.customers.length} pelanggan',
                      foreground: AppColors.muted,
                      background: AppColors.surface,
                      borderColor: AppColors.line,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: EdgeInsets.zero,
                child: customers.isEmpty
                    ? EmptyState(
                        icon: Icons.person_search_outlined,
                        title: _query.isEmpty
                            ? 'Belum ada pelanggan'
                            : 'Pelanggan tidak ditemukan',
                        message: _query.isEmpty
                            ? 'Tambahkan akun pelanggan agar mereka dapat membeli tiket bioskop.'
                            : 'Tidak ada pelanggan yang cocok dengan kata kunci “${_query.trim()}”.',
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < customers.length; i++) ...[
                            _CustomerRow(
                              customer: customers[i],
                              onEdit: () => _openForm(customers[i]),
                              onDelete: () => _delete(customers[i]),
                            ),
                            if (i != customers.length - 1)
                              const Divider(height: 1),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({
    required this.customer,
    required this.onEdit,
    required this.onDelete,
  });

  final Customer customer;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 560;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF991B1B), Color(0xFF7F1D1D)],
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              initials(customer.name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  compact
                      ? customer.email
                      : '${customer.email}  ·  ${customer.phone}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.muted,
                  ),
                ),
                if (compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    customer.phone,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 12),
            Tooltip(
              message: 'Kata sandi pelanggan',
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 11,
                      color: AppColors.faint,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      maskPassword(customer.password),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(width: 10),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 17),
            tooltip: 'Ubah pelanggan',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.goldSoft.withValues(alpha: 0.6),
              foregroundColor: const Color(0xFF92400E),
              minimumSize: const Size(34, 34),
              padding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 17),
            tooltip: 'Hapus pelanggan',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.dangerSoft,
              foregroundColor: AppColors.danger,
              minimumSize: const Size(34, 34),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

class CustomerFormSheet extends StatefulWidget {
  const CustomerFormSheet({super.key, this.customer});

  final Customer? customer;

  @override
  State<CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends State<CustomerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _password;
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    final customer = widget.customer;
    _name = TextEditingController(text: customer?.name ?? '');
    _email = TextEditingController(text: customer?.email ?? '');
    _phone = TextEditingController(text: customer?.phone ?? '');
    _password = TextEditingController(text: customer?.password ?? '123456');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    return null;
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Email wajib diisi';
    final valid = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(email);
    return valid ? null : 'Format email tidak valid';
  }

  String? _validatePhone(String? value) {
    final phone = (value ?? '').trim();
    if (phone.isEmpty) return 'Nomor HP wajib diisi';
    final valid = RegExp(r'^[0-9+\-\s]{8,18}$').hasMatch(phone);
    return valid ? null : 'Nomor HP tidak valid';
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final store = StoreScope.read(context);
    final email = _email.text.trim().toLowerCase();
    final duplicate = store.customers.any(
      (c) => c.email.toLowerCase() == email && c.id != widget.customer?.id,
    );
    if (duplicate) {
      showAppSnack(
        context,
        'Email $email sudah terdaftar pada pelanggan lain.',
        error: true,
      );
      return;
    }

    store.saveCustomer(
      Customer(
        id: widget.customer?.id ?? DateTime.now().millisecondsSinceEpoch,
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        password: _password.text.trim(),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Nama Pelanggan',
            controller: _name,
            hint: 'Nama lengkap',
            icon: Icons.person_outline_rounded,
            validator: _required,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 13),
          AppTextField(
            label: 'Email',
            controller: _email,
            hint: 'nama@email.com',
            icon: Icons.alternate_email_rounded,
            keyboardType: TextInputType.emailAddress,
            validator: _validateEmail,
          ),
          const SizedBox(height: 13),
          AppTextField(
            label: 'Nomor HP',
            controller: _phone,
            hint: '08xxxxxxxxxx',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: _validatePhone,
          ),
          const SizedBox(height: 13),
          AppTextField(
            label: 'Kata Sandi',
            controller: _password,
            hint: 'Kata sandi akun',
            icon: Icons.lock_outline_rounded,
            obscureText: !_showPassword,
            validator: (value) {
              final password = value ?? '';
              if (password.isEmpty) return 'Kata sandi wajib diisi';
              if (password.length < 6) return 'Minimal 6 karakter';
              return null;
            },
            suffix: IconButton(
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined, size: 17),
                  label: Text(
                    widget.customer == null
                        ? 'Simpan Pelanggan'
                        : 'Simpan Perubahan',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
