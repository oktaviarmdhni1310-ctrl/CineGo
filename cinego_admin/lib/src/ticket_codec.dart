import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'models.dart';
import 'sync_config.dart';

/// Encodes/decodes the payload stored inside an E-Ticket QR code.
///
/// A QR code contains the complete ticket, signed with an HMAC. This lets the
/// admin app validate a ticket immediately even when the customer app and admin
/// app cannot reach each other over the network, while still rejecting forged
/// payloads. The signed payload never contains the customer's password.
abstract final class TicketCodec {
  static const String _prefix = 'CINEGO1:';

  static String encode(Ticket ticket) {
    final payload = <String, dynamic>{
      'code': ticket.code,
      'customerId': ticket.customerId,
      'customerName': ticket.customerName,
      'title': ticket.title,
      'datetime': ticket.datetime,
      'format': ticket.format,
      'seats': ticket.seats,
      'method': ticket.method,
      'total': ticket.total,
    };
    final body = base64Url
        .encode(utf8.encode(jsonEncode(payload)))
        .replaceAll('=', '');
    return '$_prefix$body.${_signature(body)}';
  }

  /// Returns the ticket encoded in [raw], or `null` when [raw] is a plain code
  /// or the payload cannot be verified.
  static Ticket? decode(String raw) {
    final value = raw.trim();
    if (!value.startsWith(_prefix)) return null;

    final rest = value.substring(_prefix.length);
    final separator = rest.lastIndexOf('.');
    if (separator <= 0) return null;

    final body = rest.substring(0, separator);
    final signature = rest.substring(separator + 1);
    if (_signature(body) != signature) return null;

    try {
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(body))),
      );
      if (decoded is! Map) return null;
      final json = Map<String, dynamic>.from(decoded);
      json['poster'] = json['poster'] ?? '';
      json['status'] = 'active';
      final ticket = Ticket.fromJson(json);
      return ticket.code.trim().isEmpty ? null : ticket;
    } catch (_) {
      return null;
    }
  }

  /// Extracts a ticket code from a plain code or a signed QR payload.
  static String codeFrom(String raw) => decode(raw)?.code ?? raw;

  static String _signature(String body) {
    final digest = Hmac(
      sha256,
      utf8.encode(CineGoSync.token),
    ).convert(utf8.encode(body));
    return digest.toString();
  }
}
