import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/models/social.dart';
import 'package:sabah_masasi/screens/groups/breakfast_table.dart';
import 'package:sabah_masasi/widgets/member_avatar.dart';

void main() {
  test('avatarlar grupta farklıdır, yeni üye gelince değişmez', () {
    final uids = [for (var i = 0; i < 30; i++) 'kullanici$i'];
    final all = groupAvatars(uids);
    expect(all.values.map((a) => a.animal).toSet(), hasLength(30));
    final before = groupAvatars(uids.take(5));
    for (final uid in before.keys) {
      expect(all[uid], before[uid]);
    }
    // 30'dan kalabalık grupta da herkesin avatarı olur.
    expect(groupAvatars([for (var i = 0; i < 40; i++) 'u$i']), hasLength(40));
  });

  test('seçilen avatar kullanılır, otomatikler onunla çakışmaz', () {
    final auto = groupAvatars(['a', 'b']);
    final mine = Avatar(auto['b']!.animal, 4, 1);
    final result = groupAvatars(['a', 'b'], {'a': mine.code});
    expect(result['a'], mine);
    expect(result['b']!.animal, isNot(mine.animal));
    // Bozuk ya da bilinmeyen kod otomatik avatara döner.
    for (final bad in ['', '1.2', 'x.y.z', '99.0.0', '-1.0.0', '0.0.99']) {
      expect(Avatar.tryParse(bad), isNull, reason: bad);
      expect(groupAvatars(['a', 'b'], {'a': bad}), auto, reason: bad);
    }
  });

  test('üyeler katılma sırasıyla gelir', () {
    final g = Group.fromMap('g', {
      'memberIds': ['c', 'a', 'b'],
      'members': {'a': 'A', 'b': 'B', 'c': 'C'},
    });
    expect(g.members.keys, ['c', 'a', 'b']);
  });

  testWidgets('dar ekranda kalabalık masa taşmaz, oturanlar öne alınır', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BreakfastTable(
            members: {for (var i = 0; i < 13; i++) 'u$i': 'Abdurrahman $i'},
            avatars: groupAvatars([for (var i = 0; i < 13; i++) 'u$i']),
            seated: const {'u12'},
            me: 'u11',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('seated-u12')), findsOneWidget);
    expect(find.text('Sen'), findsOneWidget);
    expect(find.text('1 / 13 masada'), findsOneWidget);
    expect(find.text('+3 kişi daha'), findsOneWidget);
  });
}
