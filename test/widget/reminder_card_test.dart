import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/app.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/reminder_provider_test.dart' show FakeScheduler;

void main() {
  testWidgets('profilde hatırlatıcı açılır ve saati değiştirilir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    final fake = FakeScheduler();
    await tester.pumpWidget(
      SabahMasasiApp(store: store, reminderScheduler: fake),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Elif');
    await tester.enterText(fields.at(1), 'elif@ornek.com');
    await tester.enterText(fields.at(2), 'kahve123');
    await tester.enterText(fields.at(3), 'kahve123');
    await tester.tap(find.text('Hesap oluştur'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('reminder-switch')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('reminder-switch')));
    await tester.pumpAndSettle();
    expect(fake.calls, ['permission', 'schedule 7:0']);

    await tester.tap(find.byKey(const Key('reminder-time')));
    await tester.pumpAndSettle();
    expect(find.text('Hatırlatma saati'), findsOneWidget);
    // Saat seçiciyi yazı moduna alıp 06:30 gir.
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final inputs = find.byType(TextField);
    await tester.enterText(inputs.at(0), '6');
    await tester.enterText(inputs.at(1), '30');
    await tester.tap(find.text('Tamam').last);
    await tester.pumpAndSettle();
    expect(fake.calls.last, 'schedule 6:30');
    expect(find.text('06:30'), findsOneWidget);
  });
}
