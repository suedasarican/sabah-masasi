import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../services/journal_files.dart';
import '../../state/journal_lock_provider.dart';
import '../../state/journal_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import 'entry_card.dart';
import 'diary_book.dart';
import 'feelings_tab.dart';
import 'journal_editor_screen.dart';
import 'journal_lock.dart';

enum _MenuAction { lock, backup, restore }

/// Günlük: tek defter, duygu takvimi ve favoriler.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen>
    with SingleTickerProviderStateMixin {
  late final _tab = TabController(length: 3, vsync: this);
  final _query = TextEditingController();
  bool _searching = false;
  String? _mood;
  String? _tag;

  /// Defterde açık olan gün; null ise bugün.
  String? _day;

  bool get _filtering =>
      _query.text.trim().isNotEmpty || _mood != null || _tag != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Bugünün cevabı gün değişince de defterde kalsın.
    context.read<JournalProvider>().rememberAnswer(
      context.watch<RoutineProvider>().todayPlan,
    );
  }

  @override
  void dispose() {
    _tab.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _write([Feeling? feeling]) async {
    final journal = context.read<JournalProvider>();
    final before = journal.entries.length;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JournalEditorScreen(feeling: feeling),
      ),
    );
    // Yeni yazı bugünün sayfasındadır; defter orada açılır.
    if (mounted && journal.entries.length > before) _openDay(null);
  }

  void _openDay(String? day) {
    setState(() {
      _day = day;
      _searching = false;
      _query.clear();
      _mood = null;
      _tag = null;
    });
    _tab.animateTo(0);
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    if (_searching) {
      if (_tab.index == 1) _tab.animateTo(0);
    } else {
      _query.clear();
      _mood = null;
      _tag = null;
    }
  });

  void _filterBy({String? mood, String? tag}) {
    setState(() {
      _searching = true;
      if (mood != null) _mood = mood;
      if (tag != null) _tag = tag;
    });
    if (_tab.index == 1) _tab.animateTo(0);
  }

  Future<void> _onMenu(_MenuAction action) async {
    final lock = context.read<JournalLockProvider>();
    switch (action) {
      case _MenuAction.lock:
        if (lock.enabled) {
          await lock.disable();
          if (mounted) showSnack(context, 'Günlük kilidi kaldırıldı.');
          return;
        }
        final pin = await showNewPinDialog(context);
        if (pin == null) return;
        await lock.setPin(pin);
        if (mounted) showSnack(context, 'Günlük artık PIN ile açılacak.');
      case _MenuAction.backup:
        await _backup(lock);
      case _MenuAction.restore:
        await _restore(lock);
    }
  }

  Future<void> _backup(JournalLockProvider lock) async {
    final journal = context.read<JournalProvider>();
    final files = context.read<JournalFiles>();
    if (journal.entries.isEmpty) {
      showSnack(context, 'Yedeklenecek sayfa yok.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Günlüğü yedekle'),
        content: const Text(
          'Tüm sayfaların ve fotoğrafların tek bir dosyaya kaydedilir. '
          'Dosya şifreli değildir; yalnızca senin erişebildiğin bir yere koy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Devam'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final bytes = await journal.exportBackup();
      final saved = await lock.whileUnlocked(
        () => files.saveBackup(
          'sabah-masasi-gunluk-${dayKey(DateTime.now())}.json',
          bytes,
        ),
      );
      if (saved && mounted) showSnack(context, 'Günlüğün yedeklendi.');
    } catch (e) {
      debugPrint('Yedek kaydedilemedi: $e');
      if (mounted) showSnack(context, 'Yedek kaydedilemedi. Tekrar dene.');
    }
  }

  Future<void> _restore(JournalLockProvider lock) async {
    final journal = context.read<JournalProvider>();
    final files = context.read<JournalFiles>();
    try {
      final bytes = await lock.whileUnlocked(files.openBackup);
      if (bytes == null) return;
      final count = await journal.importBackup(bytes);
      if (!mounted) return;
      showSnack(
        context,
        count == 0
            ? 'Yedekteki sayfaların hepsi zaten günlüğünde.'
            : '$count sayfa geri yüklendi.',
      );
    } on FormatException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (e) {
      debugPrint('Yedek açılamadı: $e');
      if (mounted) showSnack(context, 'Yedek açılamadı. Tekrar dene.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final locked = context.watch<JournalLockProvider>().enabled;
    final all = journal.entries;
    final favorites = all.where((e) => e.favorite).length;
    return JournalGate(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Günlük'),
          actions: [
            IconButton(
              key: const Key('journal-search'),
              tooltip: _searching ? 'Aramayı kapat' : 'Ara ve süz',
              icon: Icon(_searching ? Icons.close : Icons.search),
              onPressed: _toggleSearch,
            ),
            PopupMenuButton<_MenuAction>(
              key: const Key('journal-menu'),
              tooltip: 'Kilit ve yedek',
              onSelected: _onMenu,
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _MenuAction.lock,
                  child: Text(locked ? 'Kilidi kaldır' : 'PIN ile kilitle'),
                ),
                const PopupMenuItem(
                  value: _MenuAction.backup,
                  child: Text('Yedek al'),
                ),
                const PopupMenuItem(
                  value: _MenuAction.restore,
                  child: Text('Yedekten geri yükle'),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            controller: _tab,
            labelColor: AppColors.espresso,
            indicatorColor: AppColors.espresso,
            unselectedLabelColor: AppColors.muted,
            tabs: [
              const Tab(text: 'Defterim'),
              const Tab(text: 'Duygular'),
              Tab(text: 'Favoriler ($favorites)'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'journal-fab',
          key: const Key('journal-write'),
          backgroundColor: AppColors.espresso,
          foregroundColor: AppColors.paper,
          onPressed: _write,
          icon: const Icon(Icons.add),
          label: const Text('Günlük yaz'),
        ),
        body: !journal.loaded
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (_searching) _searchBar(all),
                  Expanded(
                    child: TabBarView(
                      controller: _tab,
                      children: [
                        _filtering
                            ? _entryList(journal, favoritesOnly: false)
                            : DiaryBook(
                                day: _day,
                                onDay: (d) => setState(() => _day = d),
                                onPick: _write,
                                onTag: (t) => _filterBy(tag: t),
                              ),
                        FeelingsTab(
                          onMood: (m) => _filterBy(mood: m),
                          onOpenDay: _openDay,
                        ),
                        _entryList(journal, favoritesOnly: true),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _searchBar(List<JournalEntry> all) {
    final moods = <String, AppArt>{
      for (final m in all.expand((e) => e.moodLabels)) m.label: m.art,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextField(
              key: const Key('journal-query'),
              controller: _query,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Yazılarında ara',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (moods.isNotEmpty || _tag != null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(top: 8, right: 16),
              child: Row(
                spacing: 8,
                children: [
                  if (_tag != null)
                    InputChip(
                      label: Text('#$_tag'),
                      selected: true,
                      showCheckmark: false,
                      onDeleted: () => setState(() => _tag = null),
                    ),
                  for (final m in moods.entries)
                    ChoiceChip(
                      key: ValueKey('filter-${m.key}'),
                      avatar: ArtIcon(m.value, size: 22),
                      label: Text(m.key),
                      selected: _mood == m.key,
                      showCheckmark: false,
                      onSelected: (on) =>
                          setState(() => _mood = on ? m.key : null),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _entryList(JournalProvider journal, {required bool favoritesOnly}) {
    final entries = journal
        .search(query: _query.text, mood: _mood, tag: _tag)
        .where((e) => !favoritesOnly || e.favorite)
        .toList();
    // Ay başlıkları ve sayfalar tek listede; yalnızca görünenler çizilir.
    final items = <Object>[];
    String? month;
    for (final e in entries) {
      final m = DateFormat('MMMM y', 'tr_TR').format(e.createdAt);
      if (m != month) items.add(month = m);
      items.add(e);
    }

    return ListView.builder(
      key: PageStorageKey(favoritesOnly ? 'journal-favorites' : 'journal-all'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
      itemCount: items.isEmpty ? 1 : items.length,
      itemBuilder: (context, i) {
        if (items.isEmpty) return _empty();
        final item = items[i];
        if (item is! JournalEntry) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(6, 18, 6, 2),
            child: Text(
              '$item',
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontStyle: FontStyle.italic,
                color: AppColors.coffee,
              ),
            ),
          );
        }
        return Padding(
          key: ValueKey(item.id),
          padding: const EdgeInsets.only(top: 10),
          child: EntryCard(
            entry: item,
            onTag: (t) => _filterBy(tag: t),
          ),
        );
      },
    );
  }

  Widget _empty() => _filtering
      ? const EmptyState(
          art: AppArt.search,
          title: 'Eşleşen sayfa yok',
          message: 'Başka bir kelime dene ya da süzgeçleri kaldır.',
        )
      : const EmptyState(
          art: AppArt.heart,
          title: 'Henüz favorin yok',
          message: 'Dönüp okumak istediğin yazılarda kalbe dokun.',
        );
}
