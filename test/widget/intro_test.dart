import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/app.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/services/reminder_scheduler.dart';
import 'package:sabah_masasi/widgets/app_art.dart';
import 'package:sabah_masasi/widgets/app_scene.dart';
import 'package:sabah_masasi/widgets/member_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<LocalStore> start(WidgetTester tester, {Size? size}) async {
    tester.view.physicalSize = size ?? const Size(1080, 2400);
    tester.view.devicePixelRatio = size == null ? 2.6 : 1;
    addTearDown(tester.view.reset);
    final store = await LocalStore.open();
    await tester.pumpWidget(
      SabahMasasiApp(
        key: UniqueKey(),
        store: store,
        showIntro: true,
        reminderScheduler: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('karşılama sayfaları gezilir ve bir daha gösterilmez', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await start(tester);
    expect(find.text('Güne masada başla'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('intro-next')));
      await tester.pumpAndSettle();
    }
    expect(find.text('Sonra telefonu bırak'), findsOneWidget);
    await tester.tap(find.text('Masaya otur'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-email')), findsOneWidget);

    await start(tester);
    expect(find.byKey(const Key('intro-next')), findsNothing);
    expect(find.byKey(const Key('login-email')), findsOneWidget);
  });

  testWidgets('küçük telefonda atlanır, giriş ve kayıt taşmaz', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await start(tester, size: const Size(320, 568));
    await tester.tap(find.byKey(const Key('intro-skip')));
    await tester.pumpAndSettle();
    final signUp = find.text('Hesabın yok mu? Kayıt ol');
    await tester.ensureVisible(signUp);
    await tester.tap(signUp);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-name')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('her çizim ve sahnenin dosyası var', () {
    for (final path in [
      ...AppArt.values.map((a) => a.asset),
      ...AppGlyph.values.map((g) => g.asset),
      ...AppScene.values.map((s) => s.asset),
      for (final a in [...avatarAnimals, ...avatarCharms.skip(1)])
        AvatarArt.assetOf(a.file),
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('kaynak kodda emoji kalmadı', () {
    final emoji = RegExp(
      r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}]',
      unicode: true,
    );
    final hits = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            emoji.hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(hits, isEmpty);
  });
}
