import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../models/journal_entry.dart';
import '../models/session.dart';

/// Uygulamanın çizim seti (`assets/art/*.svg`). Emoji yerine kullanılır:
/// hepsi aynı kontur kalınlığında ve uygulamanın paletinde çizilmiştir.
enum AppArt {
  // Seans aşamaları
  warmup('warmup'),
  focus('focus'),
  peak('peak'),
  cooldown('cooldown'),
  // Ruh hâlleri: fincanın köpüğündeki yüzler
  moodLow('mood_low'),
  moodMeh('mood_meh'),
  moodOk('mood_ok'),
  moodGood('mood_good'),
  moodGreat('mood_great'),
  // Günlükteki duygular
  feelingHappy('feeling_happy'),
  feelingThoughtful('feeling_thoughtful'),
  feelingPeaceful('feeling_peaceful'),
  feelingCalm('feeling_calm'),
  feelingSad('feeling_sad'),
  feelingTired('feeling_tired'),
  feelingHopeful('feeling_hopeful'),
  feelingExcited('feeling_excited'),
  feelingMelancholic('feeling_melancholic'),
  feelingAnxious('feeling_anxious'),
  // Boş ekranlar
  teapot('teapot'),
  offline('offline'),
  emptyChair('empty_chair'),
  books('books'),
  search('search'),
  notFound('not_found'),
  openBook('open_book'),
  finished('finished'),
  chat('chat'),
  heart('heart'),
  pageNote('page_note'),
  celebrate('celebrate'),
  // Skor tablosu
  medalGold('medal_gold'),
  medalSilver('medal_silver'),
  medalBronze('medal_bronze'),
  // Küçük işaretler
  streak('streak'),
  lock('lock'),
  spoiler('spoiler'),
  phoneAway('phone_away');

  const AppArt(this._file);
  final String _file;

  String get asset => 'assets/art/$_file.svg';
}

/// Alt menü ve kartlardaki tek renkli çizgi ikonlar (`assets/icons/*.svg`).
/// Rengi ve boyutu [IconTheme]'den alır; Material ikonlarının yerine geçer.
enum AppGlyph {
  today,
  library,
  journal,
  groups,
  profile,
  timer,
  puzzle,
  sudoku,
  crossword,
  seating,
  words,
  cup,
  flame,
  trophy,
  bookmark,
  mood,
  calendar,
  alarm,
  mail,
  lock,
  user,
  hint,
  paper,
  key;

  String get asset => 'assets/icons/$name.svg';
}

/// [AppArt] çizimini gösterir. [label] verilmezse ekran okuyucu atlar
/// (yanındaki metin zaten aynı bilgiyi verir).
class ArtIcon extends StatelessWidget {
  const ArtIcon(this.art, {super.key, this.size = 48, this.label});

  final AppArt art;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    art.asset,
    width: size,
    height: size,
    semanticsLabel: label,
    excludeFromSemantics: label == null,
  );
}

/// [AppGlyph] çizgi ikonu; `Icon` ile aynı yerde kullanılabilir.
class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, this.size, this.color});

  final AppGlyph glyph;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    // Center: InputDecoration gibi kutuyu büyüten yerlerde boyut korunur.
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SvgPicture.asset(
        glyph.asset,
        width: s,
        height: s,
        excludeFromSemantics: true,
        colorFilter: ColorFilter.mode(
          color ?? theme.color ?? const Color(0xFF000000),
          BlendMode.srcIn,
        ),
      ),
    );
  }
}

/// Çizim + metin: bitiş kutlamaları ve küçük notlar için tek satır.
class ArtLine extends StatelessWidget {
  const ArtLine({
    super.key,
    required this.art,
    required this.text,
    this.style,
    this.size = 28,
    this.alignment = MainAxisAlignment.center,
  });

  final AppArt art;
  final String text;
  final TextStyle? style;
  final double size;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: alignment,
    children: [
      ArtIcon(art, size: size),
      const SizedBox(width: 8),
      Flexible(child: Text(text, style: style)),
    ],
  );
}

extension SessionStageArt on SessionStage {
  AppArt get art => switch (this) {
    SessionStage.warmup => AppArt.warmup,
    SessionStage.focus => AppArt.focus,
    SessionStage.peak => AppArt.peak,
    SessionStage.cooldown => AppArt.cooldown,
  };
}

extension FeelingArt on Feeling {
  AppArt get art => switch (this) {
    Feeling.happy => AppArt.feelingHappy,
    Feeling.thoughtful => AppArt.feelingThoughtful,
    Feeling.peaceful => AppArt.feelingPeaceful,
    Feeling.calm => AppArt.feelingCalm,
    Feeling.sad => AppArt.feelingSad,
    Feeling.tired => AppArt.feelingTired,
    Feeling.hopeful => AppArt.feelingHopeful,
    Feeling.excited => AppArt.feelingExcited,
    Feeling.melancholic => AppArt.feelingMelancholic,
    Feeling.anxious => AppArt.feelingAnxious,
  };
}

/// [JournalEntry.moodLabels] öğelerinin çizimi.
extension MoodLabelArt on ({Enum value, String label}) {
  AppArt get art => switch (value) {
    final Feeling f => f.art,
    final Mood m => m.art,
    _ => AppArt.pageNote,
  };
}

extension MoodArt on Mood {
  AppArt get art => switch (this) {
    Mood.low => AppArt.moodLow,
    Mood.meh => AppArt.moodMeh,
    Mood.ok => AppArt.moodOk,
    Mood.good => AppArt.moodGood,
    Mood.great => AppArt.moodGreat,
  };
}
