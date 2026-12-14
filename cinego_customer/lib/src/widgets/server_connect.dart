import 'package:flutter/material.dart';

import '../scope.dart';
import '../theme.dart';
import 'ui.dart';

/// Lets the customer connect to the admin phone. It is reachable from the
/// Beranda banner so guests can fix the connection before logging in.
Future<void> showServerConnectDialog(BuildContext context) async {
  final store = StoreScope.read(context);
  final controller = TextEditingController(text: store.apiBaseUrl);

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      var busy = false;
      var autoTried = false;
      String? message;
      bool? success;

      return StatefulBuilder(
        builder: (dialogContext, setState) {
          Future<void> connect({required bool discover}) async {
            if (busy) return;
            setState(() {
              busy = true;
              success = null;
              message = discover
                  ? 'Mencari aplikasi admin di Wi-Fi yang sama...'
                  : 'Menghubungkan ke server...';
            });

            var ok = false;
            if (discover) {
              final found = await store.autoDiscoverServer(scanSubnet: true);
              if (found != null) {
                controller.text = found;
                ok = await store.testApiConnection();
              }
            } else {
              store.setApiBaseUrl(controller.text);
              ok = await store.testApiConnection();
            }

            var detail = '';
            if (ok) {
              controller.text = store.apiBaseUrl;
              final tickets = await store.syncAllTickets();
              final customers = await store.syncAllCustomers();
              await store.refreshMovies(force: true);
              await store.refreshTickets();
              detail =
                  ' $tickets tiket dan $customers pelanggan dikirim ulang.';
            }

            if (!dialogContext.mounted) return;
            setState(() {
              busy = false;
              success = ok;
              message = ok
                  ? 'Terhubung ke ${store.apiBaseUrl}.$detail'
                  : 'Server belum terjangkau. Pastikan aplikasi admin sedang '
                        'terbuka, kedua HP memakai Wi-Fi yang sama, lalu '
                        'masukkan alamat IP Wi-Fi yang tampil di menu '
                        'Validasi E-Ticket aplikasi admin.';
            });
          }

          // Try to find the admin phone automatically the first time the
          // dialog opens. Most users do not know the admin's IP address, so
          // this removes the manual step when auto-discovery works.
          if (!autoTried) {
            autoTried = true;
            if (!store.serverOnline) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (dialogContext.mounted && !busy) connect(discover: true);
              });
            }
          }

          return AlertDialog(
            title: const Text('Hubungkan ke Aplikasi Admin'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Sinkronisasi film, pelanggan, dan tiket memerlukan '
                    'koneksi ke aplikasi admin. Alamat IP ada di menu '
                    'Validasi E-Ticket → Server Sinkronisasi.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Alamat Server',
                    controller: controller,
                    hint: 'cth: http://192.168.1.10:8080',
                    icon: Icons.dns_outlined,
                    keyboardType: TextInputType.url,
                    textCapitalization: TextCapitalization.none,
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          success == true
                              ? Icons.check_circle_rounded
                              : success == false
                              ? Icons.error_outline_rounded
                              : Icons.sync_rounded,
                          size: 16,
                          color: success == true
                              ? AppColors.success
                              : success == false
                              ? AppColors.danger
                              : AppColors.muted,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            message!,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.5,
                              color: success == true
                                  ? AppColors.success
                                  : success == false
                                  ? AppColors.danger
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Tutup'),
              ),
              TextButton(
                onPressed: busy ? null : () => connect(discover: true),
                child: const Text('Cari Otomatis'),
              ),
              FilledButton(
                onPressed: busy ? null : () => connect(discover: false),
                child: busy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Hubungkan'),
              ),
            ],
          );
        },
      );
    },
  );

  controller.dispose();
}
