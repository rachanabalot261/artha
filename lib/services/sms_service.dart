import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/models/transaction_model.dart';
import 'sms_parser.dart';

/// The user, or Android, did not allow to read messages.
class SmsNotAllowedException implements Exception {
  const SmsNotAllowedException();
}

/// Reads the inbox through a small channel, see MainActivity.kt.
class SmsService {
  const SmsService();

  static const _channel = MethodChannel('artha/sms');

  /// The payments in the messages that arrived since [since], oldest first.
  /// Asks for the permission first, if the user hasn't given it yet.
  Future<List<TransactionModel>> readSmsTransactions(DateTime since) async {
    if (!await Permission.sms.request().isGranted) {
      throw const SmsNotAllowedException();
    }
    final messages = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'readInbox', {'since': since.millisecondsSinceEpoch});
    return [
      for (final m in messages ?? const <Map<Object?, Object?>>[])
        SmsParser.parse(
          m['body'] as String,
          DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
          sender: m['sender'] as String,
        ),
    ].nonNulls.toList();
  }
}
