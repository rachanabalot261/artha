import 'dart:async';
import 'package:artha/app.dart';
import 'package:artha/core/database/database_helper.dart';
import 'package:artha/core/models/chat_settings.dart';
import 'package:artha/core/models/transaction_model.dart';
import 'package:artha/core/providers/ai_provider.dart';
import 'package:artha/core/providers/app_state_provider.dart';
import 'package:artha/core/providers/transaction_provider.dart';
import 'package:artha/core/security/auth_service.dart';
import 'package:artha/core/security/key_manager.dart';
import 'package:artha/services/ai_services.dart';
import 'package:artha/services/sms_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database.dart';

/// The whole app with an empty database, and with stand-ins for everything
/// that needs a phone or a laptop. Tests change the fields before [start].
class FakeApp {
  FakeApp({bool firstStart = false, DatabaseHelper? db})
      : db = db ?? emptyDatabase(exists: !firstStart);

  final DatabaseHelper db;
  DateTime now = DateTime(2026, 12, 15, 18);
  final auth = FakeAuth();
  final keys = FakeKeys();
  final sms = FakeSms();
  final ai = FakeAi();

  Widget build() => ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
          authServiceProvider.overrideWithValue(auth),
          keyManagerProvider.overrideWithValue(keys),
          smsServiceProvider.overrideWithValue(sms),
          aiServiceProvider.overrideWithValue(ai),
        ],
        child: const ArthaApp(),
      );

  /// Shows the app on a phone of 390 x 844 points.
  Future<void> start(WidgetTester tester,
      {Size size = const Size(390, 844), double textScale = 1}) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }

  /// Opens the app without a lock and goes to one of the four tabs.
  Future<void> open(WidgetTester tester, String tab) async {
    auth.phoneHasLock = false;
    await start(tester);
    await goTo(tester, tab);
  }

  Future<void> goTo(WidgetTester tester, String tab) async {
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text(tab)));
    await tester.pumpAndSettle();
  }
}

/// Settings as they were saved on the phone before the app started
void savedSettings({bool agreed = false, String address = ''}) =>
    SharedPreferences.setMockInitialValues(
        {'chat_agreed': agreed, 'chat_address': address});

class FakeAuth implements AuthService {
  bool phoneHasLock = true;
  AuthResult result = AuthResult.success;
  int prompts = 0;

  @override
  Future<bool> isSupported() async => phoneHasLock;

  @override
  Future<AuthResult> authenticate() async {
    prompts++;
    return result;
  }

  @override
  String label(AuthResult r) => AuthService.instance.label(r);
}

class FakeKeys implements KeyManager {
  bool found = true;

  @override
  Future<bool> hasKey() async => found;

  @override
  Future<String> getOrCreateKey({required bool databaseExists}) async => 'key';
}

class FakeSms implements SmsService {
  List<TransactionModel> inbox = [];
  Object? error;
  DateTime? askedSince;

  @override
  Future<List<TransactionModel>> readSmsTransactions(DateTime since) async {
    askedSince = since;
    if (error != null) throw error!;
    return inbox;
  }
}

/// Remembers what would have been sent. The test plays the laptop's part.
class FakeAi implements AiService {
  final questions = <String>[];
  final contexts = <String>[];
  var answer = StreamController<String>();

  @override
  Duration get patience => Duration.zero;

  @override
  Stream<String> ask(String question,
      {required ChatSettings settings,
      required Future<String> Function() context}) async* {
    if (!settings.agreed) throw StateError('asked without consent');
    questions.add(question);
    contexts.add(await context());
    await for (final piece in answer.stream) {
      yield piece; // an error ends the answer, as in the real service
    }
  }
}
