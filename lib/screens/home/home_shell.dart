import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/routine_provider.dart';

import '../groups/groups_screen.dart';
import '../journal/journal_screen.dart';
import '../library/library_screen.dart';
import '../profile/profile_screen.dart';
import 'today_screen.dart';
import '../../widgets/app_art.dart';

/// Alt gezinme çubuğuyla beş ana sekme.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Uygulama arka plandan dönünce gün değişmiş olabilir (ör. dün akşam
  /// açık bırakılan uygulama sabah açılır): bugünün planını ve menüsünü yenile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<RoutineProvider>().refreshIfNewDay();
    }
  }

  static const _pages = [
    TodayScreen(),
    LibraryScreen(),
    JournalScreen(),
    GroupsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack sekmeler arasında geçişte kaydırma konumunu korur.
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: GlyphIcon(AppGlyph.today),
            label: 'Bugün',
          ),
          NavigationDestination(
            icon: GlyphIcon(AppGlyph.library),
            label: 'Kitaplık',
          ),
          NavigationDestination(
            icon: GlyphIcon(AppGlyph.journal),
            label: 'Günlük',
          ),
          NavigationDestination(
            icon: GlyphIcon(AppGlyph.groups),
            label: 'Gruplar',
          ),
          NavigationDestination(
            icon: GlyphIcon(AppGlyph.profile),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
