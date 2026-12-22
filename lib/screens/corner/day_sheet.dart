import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../data/cups.dart';
import '../../data/morning_map.dart';
import '../../models/journal_entry.dart';
import '../../widgets/cup_art.dart';

/// Takvimde bir güne dokununca açılan sabah özeti.
Future<void> showDaySheet(
  BuildContext context, {
  required DayMark mark,
  required CupStyle cup,
  String? journalLine,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    // Küçük ekranda ve büyük yazıda içerik kaydırılabilsin.
    isScrollControlled: true,
    backgroundColor: AppColors.paper,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CupArt(
                    style: cup,
                    size: 72,
                    coffee: coffeeForMood(mark.mood),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('d MMMM', 'tr_TR').format(mark.day),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          DateFormat('EEEE', 'tr_TR').format(mark.day) +
                              (mark.onPaper ? ' · kâğıtta' : ''),
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _Row('Masada geçen süre', formatDuration(mark.seconds)),
              if (mark.sessions > 1) _Row('Seans', '${mark.sessions}'),
              _Row('Çözülen bulmaca', '${mark.puzzles}'),
              _Row('Okunan sayfa', '${mark.pages}'),
              _Row(
                'Ruh hâli',
                mark.mood == null
                    ? 'Seçilmedi'
                    : Mood.fromScore(mark.mood!.round()).label,
              ),
              if (journalLine != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.only(left: 14),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(color: AppColors.latte, width: 2),
                    ),
                  ),
                  child: Text(
                    journalLine,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppFonts.serif,
                      fontStyle: FontStyle.italic,
                      fontSize: 16,
                      height: 1.45,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.foam)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
