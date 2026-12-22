import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/daily_content.dart';
import '../../core/text_utils.dart';
import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../services/journal_files.dart';
import '../../state/journal_lock_provider.dart';
import '../../state/journal_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import 'entry_card.dart';
import 'feeling_picker.dart';
import 'journal_lock.dart';
import 'journal_photo.dart';
import 'notebook.dart';

/// Yeni sayfa yazma ya da var olan sayfayı ([entry]) düzenleme.
///
/// Yazılanlar yarım saniyede bir taslak olarak saklanır; uygulama kapansa
/// da sayfa yeniden açılınca kaldığı yerden devam eder.
class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({super.key, this.entry, this.feeling});

  final JournalEntry? entry;

  /// Yeni sayfada baştan seçili gelecek duygu.
  final Feeling? feeling;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  static const _maxPhotos = 4;

  /// Kutusuz alan: yazı doğrudan defter sayfasının üzerindedir.
  static InputDecoration _onPaper(String hint) => InputDecoration(
    hintText: hint,
    isCollapsed: true,
    contentPadding: EdgeInsets.zero,
    filled: false,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
  );

  final _title = TextEditingController();
  final _text = TextEditingController();
  final _tag = TextEditingController();
  List<Feeling> _feelings = [];
  Mood? _mood;
  List<String> _tags = [];
  List<String> _photos = [];
  String? _prompt;

  late final JournalProvider _journal;
  late final AppLifecycleListener _lifecycle;
  late int _promptIndex;
  Timer? _timer;

  bool _ready = false;
  bool _dirty = false;
  bool _saving = false;
  bool _closed = false;
  bool _restored = false;
  bool _allFeelings = false;

  bool get _isNew => widget.entry == null;
  String get _draftKey => widget.entry?.id ?? JournalProvider.newDraft;

  JournalEntry get _current => JournalEntry(
    id: _draftKey,
    createdAt: widget.entry?.createdAt ?? DateTime.now(),
    title: _title.text.trim(),
    text: _text.text.trim(),
    feelings: _feelings,
    // Duygu seçilince seanstaki tek ruh hâlinin yerini alır.
    mood: _feelings.isEmpty ? _mood : null,
    tags: _tags,
    photos: _photos,
    favorite:
        _journal.byId(_draftKey)?.favorite ?? widget.entry?.favorite ?? false,
    fromSession: widget.entry?.fromSession ?? false,
    prompt: _prompt,
  );

  @override
  void initState() {
    super.initState();
    _journal = context.read<JournalProvider>();
    _promptIndex = writingPrompts.indexOf(
      context.read<RoutineProvider>().todayContent.writingPrompt,
    );
    _lifecycle = AppLifecycleListener(onHide: _saveDraft);
    _start();
  }

  Future<void> _start() async {
    final draft = await _journal.loadDraft(_draftKey);
    if (!mounted) return;
    setState(() {
      final source = draft ?? widget.entry;
      if (source != null) _fill(source);
      final f = widget.feeling;
      if (f != null && !_feelings.contains(f)) {
        _feelings = [..._feelings, f].take(Feeling.maxPerEntry).toList();
      }
      _restored = draft != null;
      _dirty = draft != null;
      _ready = true;
    });
    _title.addListener(_changed);
    _text.addListener(_changed);
  }

  void _fill(JournalEntry e) {
    _title.text = e.title;
    _text.text = e.text;
    _feelings = [...e.feelings];
    _mood = e.mood;
    _tags = [...e.tags];
    _photos = [...e.photos];
    _prompt = e.prompt;
    _allFeelings = e.feelings.any((f) => !Feeling.main.contains(f));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _title.dispose();
    _text.dispose();
    _tag.dispose();
    super.dispose();
  }

  void _changed() {
    if (_closed) return;
    // İmlecin yer değiştirmesi de dinleyiciyi çağırır; o değişiklik değildir.
    if (!_dirty &&
        _title.text == (widget.entry?.title ?? '') &&
        _text.text == (widget.entry?.text ?? '')) {
      return;
    }
    _touch(() {});
  }

  void _touch(VoidCallback change) {
    setState(() {
      change();
      _dirty = true;
    });
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _saveDraft);
  }

  void _saveDraft() {
    if (_closed || !_dirty) return;
    _timer?.cancel();
    unawaited(_journal.saveDraft(_draftKey, _current));
  }

  /// Bu ekranda eklenmiş ama kaydedilmemiş fotoğraflar.
  Iterable<String> get _unsavedPhotos =>
      _photos.where((p) => !(widget.entry?.photos.contains(p) ?? false));

  Future<void> _save() async {
    if (_saving || !_ready) return;
    _addTag();
    if (_current.isBlank) {
      showSnack(context, 'Boş sayfa kaydedilmez. Birkaç kelime yaz.');
      return;
    }
    setState(() => _saving = true);
    _closed = true;
    _timer?.cancel();
    final navigator = Navigator.of(context);
    final e = _current;
    try {
      if (_isNew) {
        await _journal.add(
          title: e.title,
          text: e.text,
          mood: e.mood,
          feelings: e.feelings,
          tags: e.tags,
          photos: e.photos,
          prompt: e.prompt,
        );
      } else {
        await _journal.update(e);
      }
      await _journal.clearDraft(_draftKey);
    } catch (e) {
      debugPrint('Sayfa kaydedilemedi: $e');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _closed = false;
      });
      showSnack(context, 'Sayfa kaydedilemedi. Tekrar dene.');
      return;
    }
    if (mounted) navigator.pop();
  }

  Future<void> _discard() async {
    _closed = true;
    _timer?.cancel();
    final photos = _unsavedPhotos.toList();
    await _journal.clearDraft(_draftKey);
    for (final p in photos) {
      await _journal.photos.delete(p);
    }
  }

  Future<void> _confirmClose() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sayfa kaydedilmedi'),
        content: const Text(
          'Taslak olarak bırakırsan sonra kaldığın yerden devam edersin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(_isNew ? 'Sil ve çık' : 'Değişiklikleri sil'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'draft'),
            child: const Text('Taslak bırak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Yazmaya devam'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    final navigator = Navigator.of(context);
    if (choice == 'discard') {
      await _discard();
    } else {
      _timer?.cancel();
      await _journal.saveDraft(_draftKey, _current);
      _closed = true;
    }
    if (mounted) navigator.pop();
  }

  /// Geri yüklenen taslağı bırakıp boş sayfayla (ya da sayfanın kayıtlı
  /// hâliyle) baştan başlar.
  Future<void> _startOver() async {
    _timer?.cancel();
    final photos = _unsavedPhotos.toList();
    _closed = true;
    setState(() {
      _fill(
        widget.entry ??
            JournalEntry(id: '', createdAt: DateTime.now(), text: ''),
      );
      _restored = false;
      _dirty = false;
    });
    _closed = false;
    await _journal.clearDraft(_draftKey);
    for (final p in photos) {
      await _journal.photos.delete(p);
    }
  }

  void _toggleFeeling(Feeling f) {
    if (_feelings.contains(f)) {
      _touch(() => _feelings = [..._feelings]..remove(f));
    } else if (_feelings.length == Feeling.maxPerEntry) {
      showSnack(context, 'En fazla ${Feeling.maxPerEntry} duygu seçebilirsin.');
    } else {
      _touch(() => _feelings = [..._feelings, f]);
    }
  }

  void _addTag([String? value]) {
    final tags = (value ?? _tag.text)
        .split(RegExp(r'[\s,#]+'))
        .map(lowerTurkish)
        .where((t) => t.isNotEmpty && !_tags.contains(t))
        .toSet();
    if (value == null) _tag.clear();
    if (tags.isNotEmpty) _touch(() => _tags = [..._tags, ...tags]);
  }

  Future<void> _addPhoto() async {
    final files = context.read<JournalFiles>();
    final lock = context.read<JournalLockProvider>();
    _saveDraft();
    try {
      final bytes = await lock.whileUnlocked(files.pickPhoto);
      if (bytes == null) return;
      final name = await _journal.photos.save(bytes);
      if (!mounted || _closed) {
        await _journal.photos.delete(name);
        return;
      }
      _touch(() => _photos = [..._photos, name]);
    } catch (e) {
      debugPrint('Fotoğraf eklenemedi: $e');
      if (mounted) showSnack(context, 'Fotoğraf eklenemedi. Tekrar dene.');
    }
  }

  void _removePhoto(String name) {
    final saved = widget.entry?.photos.contains(name) ?? false;
    _touch(() => _photos = [..._photos]..remove(name));
    // Kayıtlı fotoğraf, sayfa kaydedilince silinir (vazgeçilebilir).
    if (!saved) unawaited(_journal.photos.delete(name));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty || _closed || _current.isBlank && _isNew,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          // Boşaltılmış yeni sayfanın eski taslağı da kalmasın.
          if (!_closed && _dirty) unawaited(_discard());
        } else if (!_closed) {
          _confirmClose();
        }
      },
      child: JournalGate(
        child: Scaffold(
          appBar: AppBar(
            title: Text(_isNew ? 'Yeni sayfa' : 'Sayfayı düzenle'),
            actions: [
              TextButton(
                key: const Key('journal-save'),
                onPressed: _saving ? null : _save,
                child: const Text('Kaydet'),
              ),
            ],
          ),
          body: !_ready
              ? const SizedBox.shrink()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 32),
                  children: [
                    if (_restored) _draftBanner(),
                    NotebookPage(hasCover: true, child: _page(context)),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _draftBanner() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 4, 6),
    child: Row(
      children: [
        const Expanded(
          child: Text(
            'Taslağın geri yüklendi.',
            style: TextStyle(color: AppColors.muted),
          ),
        ),
        TextButton(onPressed: _startOver, child: const Text('Baştan başla')),
      ],
    ),
  );

  Widget _page(BuildContext context) {
    final suggestions = _journal.tags
        .where((t) => !_tags.contains(t))
        .take(5)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          entryDateLabel(_current.createdAt),
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        _feelingPicker(),
        const SizedBox(height: 8),
        TextField(
          key: const Key('journal-title'),
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          maxLines: null,
          keyboardType: TextInputType.text,
          style: Theme.of(context).textTheme.titleLarge,
          decoration: _onPaper('Başlık (isteğe bağlı)'),
        ),
        const SizedBox(height: 10),
        _promptRow(),
        const SizedBox(height: 6),
        Ruled.lines(
          context,
          child: TextField(
            key: const Key('journal-text'),
            controller: _text,
            autofocus: _isNew,
            minLines: 10,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            strutStyle: Ruled.strut,
            style: Ruled.style,
            decoration: _onPaper('Aklından geçenleri yaz…'),
          ),
        ),
        const SizedBox(height: 16),
        if (_tags.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in _tags)
                TagPill(
                  t,
                  onRemove: () => _touch(() => _tags = [..._tags]..remove(t)),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          key: const Key('journal-tag'),
          controller: _tag,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onChanged: (v) {
            if (v.trim().isNotEmpty && RegExp(r'[\s,]$').hasMatch(v)) _addTag();
          },
          onSubmitted: (_) => _addTag(),
          decoration: const InputDecoration(
            isDense: true,
            prefixIcon: Icon(Icons.sell_outlined, size: 18),
            hintText: 'Etiket ekle',
          ),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in suggestions)
                Opacity(
                  opacity: 0.75,
                  child: TagPill(t, onTap: () => _addTag(t)),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final p in _photos)
              Stack(
                key: ValueKey(p),
                clipBehavior: Clip.none,
                children: [
                  JournalPhoto(p, size: 92),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton.filled(
                      tooltip: 'Fotoğrafı kaldır',
                      iconSize: 16,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () => _removePhoto(p),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            if (_photos.length < _maxPhotos)
              OutlinedButton.icon(
                key: const Key('journal-add-photo'),
                onPressed: _addPhoto,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Fotoğraf ekle'),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const GlyphIcon(AppGlyph.lock, size: 15, color: AppColors.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${_current.wordCount} kelime · yalnızca bu cihazda',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _feelingPicker() {
    final shown = _allFeelings ? Feeling.values : Feeling.main;
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth / (c.maxWidth < 420 ? 4 : 6);
        return Wrap(
          runSpacing: 4,
          children: [
            for (final f in shown)
              SizedBox(
                width: width,
                child: FeelingButton(
                  key: ValueKey('feeling-${f.name}'),
                  feeling: f,
                  selected: _feelings.contains(f),
                  onTap: () => _toggleFeeling(f),
                ),
              ),
            if (!_allFeelings)
              SizedBox(
                width: width,
                child: TextButton(
                  onPressed: () => setState(() => _allFeelings = true),
                  child: const FittedBox(child: Text('Daha fazla')),
                ),
              ),
            // Seansta seçilen ruh hâli, duygu seçilene kadar geçerlidir.
            if (_mood != null && _feelings.isEmpty)
              SizedBox(
                width: c.maxWidth,
                child: ArtLine(
                  art: _mood!.art,
                  text: 'Seansta seçtiğin: ${_mood!.label}',
                  size: 26,
                  alignment: MainAxisAlignment.start,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _promptRow() {
    const style = TextStyle(
      fontFamily: AppFonts.serif,
      fontStyle: FontStyle.italic,
      color: AppColors.coffee,
    );
    if (_prompt != null) {
      return Row(
        children: [
          Expanded(child: Text(_prompt!, style: style)),
          IconButton(
            tooltip: 'İpucunu kaldır',
            iconSize: 18,
            icon: const Icon(Icons.close),
            onPressed: () => _touch(() => _prompt = null),
          ),
        ],
      );
    }
    if (!_isNew) return const SizedBox.shrink();
    final idea = writingPrompts[_promptIndex];
    return Row(
      children: [
        Expanded(
          child: InkWell(
            key: const Key('journal-prompt'),
            onTap: () => _touch(() => _prompt = idea),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text.rich(
                TextSpan(
                  text: idea,
                  style: style,
                  children: const [
                    TextSpan(
                      text: '  Bunu yaz',
                      style: TextStyle(
                        fontFamily: AppFonts.sans,
                        fontStyle: FontStyle.normal,
                        fontWeight: FontWeight.w800,
                        color: AppColors.sageDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Başka bir ipucu',
          iconSize: 20,
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(
            () => _promptIndex = (_promptIndex + 1) % writingPrompts.length,
          ),
        ),
      ],
    );
  }
}
