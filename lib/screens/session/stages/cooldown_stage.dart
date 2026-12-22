import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../models/journal_entry.dart';
import '../../../state/journal_provider.dart';
import '../../../state/routine_provider.dart';
import '../../../state/session_controller.dart';
import '../session_screen.dart';
import '../../../widgets/app_art.dart';

/// Soğuma: serbest yazım ve ruh hâli. Yazılanlar yalnızca kullanıcının
/// kendi günlüğüne kaydedilir.
class CooldownStage extends StatefulWidget {
  const CooldownStage({super.key, required this.hooks});

  final StageHooks hooks;

  @override
  State<CooldownStage> createState() => _CooldownStageState();
}

class _CooldownStageState extends State<CooldownStage> {
  final _text = TextEditingController();
  Mood? _mood;
  late final String _prompt;

  /// Uygulama kapanırsa yazı kaybolmasın diye taslak saklanır; açılışta
  /// günlüğe eklenir (bkz. [JournalProvider.load]).
  late final JournalProvider _journal;
  late final AppLifecycleListener _lifecycle;
  Timer? _draftTimer;

  @override
  void initState() {
    super.initState();
    _prompt = context.read<RoutineProvider>().todayContent.writingPrompt;
    _journal = context.read<JournalProvider>();
    _lifecycle = AppLifecycleListener(onHide: _saveDraft);
    _text.addListener(_onChanged);
    widget.hooks.onLeave = _save;
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _lifecycle.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onChanged() {
    setState(() {});
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 500), _saveDraft);
  }

  void _saveDraft() {
    // Aşama kaydedildiyse taslak artık gereksizdir.
    if (_saved) return;
    _draftTimer?.cancel();
    _journal.saveDraft(
      JournalProvider.sessionDraft,
      JournalEntry(
        id: JournalProvider.sessionDraft,
        createdAt: DateTime.now(),
        text: _text.text,
        mood: _mood,
        fromSession: true,
        prompt: _prompt,
      ),
    );
  }

  bool _saved = false;

  int get _wordCount => _text.text.trim().isEmpty
      ? 0
      : _text.text.trim().split(RegExp(r'\s+')).length;

  Future<void> _save() async {
    final controller = context.read<SessionController>();
    controller.moodScore = _mood?.score;
    _saved = true;
    _draftTimer?.cancel();
    if (_text.text.trim().isEmpty) {
      await _journal.clearDraft(JournalProvider.sessionDraft);
      return;
    }
    final entry = await _journal.add(
      text: _text.text,
      mood: _mood,
      fromSession: true,
      prompt: _prompt,
    );
    await _journal.clearDraft(JournalProvider.sessionDraft);
    controller.journalWords = entry.wordCount;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Bu sabah nasıl hissediyorsun?',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final m in Mood.values)
              Tooltip(
                message: m.label,
                child: InkWell(
                  key: Key('mood-${m.name}'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    setState(() => _mood = m);
                    _onChanged();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _mood == m ? AppColors.latte : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ArtIcon(m.art, size: 46, label: m.label),
                  ),
                ),
              ),
          ],
        ),
        if (_mood != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _mood!.label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          _prompt,
          style: const TextStyle(
            fontFamily: AppFonts.serif,
            fontStyle: FontStyle.italic,
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('cooldown-text'),
          controller: _text,
          minLines: 8,
          maxLines: 16,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            fontFamily: AppFonts.serif,
            fontSize: 16,
            height: 1.6,
          ),
          decoration: const InputDecoration(
            hintText: 'Düzeltmeden, durmadan yaz. Kimse okumayacak.',
            fillColor: AppColors.paper,
          ),
        ),
        const SizedBox(height: 6),
        ArtLine(
          art: AppArt.lock,
          size: 18,
          alignment: MainAxisAlignment.end,
          text: '$_wordCount kelime · yalnızca sen görebilirsin',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}
