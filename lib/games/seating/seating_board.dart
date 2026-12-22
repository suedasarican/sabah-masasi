import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import 'seating.dart';
import '../../widgets/app_art.dart';

/// Oynanabilir "Masa düzeni". Önce bir misafire, sonra bir sandalyeye
/// dokunulur. Dolu sandalyeye dokunmak misafiri kaldırır. Kesin olarak
/// çiğnenen ipuçları kırmızı görünür.
class SeatingGame extends StatefulWidget {
  const SeatingGame({super.key, required this.puzzle, this.onSolved});

  final SeatingPuzzle puzzle;
  final void Function(Duration elapsed)? onSolved;

  @override
  State<SeatingGame> createState() => _SeatingGameState();
}

class _SeatingGameState extends State<SeatingGame> {
  late final List<int> _seatOf = List.filled(widget.puzzle.size, -1);
  int? _guest;
  bool _solved = false;
  final _stopwatch = Stopwatch()..start();

  SeatingPuzzle get _p => widget.puzzle;

  int? _guestAt(int seat) {
    final i = _seatOf.indexOf(seat);
    return i < 0 ? null : i;
  }

  void _tapGuest(int g) {
    if (_solved) return;
    setState(() => _guest = _guest == g ? null : g);
  }

  void _tapSeat(int seat) {
    if (_solved) return;
    final sitting = _guestAt(seat);
    setState(() {
      if (_guest == null) {
        // Seçili misafir yoksa: oturanı kaldır.
        if (sitting != null) _seatOf[sitting] = -1;
        return;
      }
      if (sitting != null) _seatOf[sitting] = -1;
      _seatOf[_guest!] = seat;
      _guest = null;
    });
    if (_p.isSolvedBy(_seatOf)) {
      _stopwatch.stop();
      setState(() {
        _solved = true;
        _guest = null;
      });
      widget.onSolved?.call(_stopwatch.elapsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allSeated = !_seatOf.contains(-1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Masa ve sandalyeler (soldan sağa 1, 2, 3…)
        Container(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          decoration: BoxDecoration(
            color: AppColors.foam,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Container(
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.coffee,
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var s = 0; s < _p.size; s++) Expanded(child: _seat(s)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_solved)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: ArtLine(
              art: AppArt.teapot,
              text: 'Herkes yerini buldu, afiyet olsun!',
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 18,
                color: AppColors.sageDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else ...[
          Text(
            _guest == null
                ? 'Bir misafir seç, sonra sandalyesine dokun.'
                : '${_p.names[_guest!]} nereye otursun?',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var g = 0; g < _p.size; g++)
                ChoiceChip(
                  key: Key('guest-$g'),
                  avatar: CircleAvatar(
                    backgroundColor: AppColors.latte,
                    child: Text(
                      _p.names[g][0],
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  label: Text(_p.names[g]),
                  selected: _guest == g,
                  onSelected: (_) => _tapGuest(g),
                ),
            ],
          ),
          if (allSeated && !_solved)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Herkes oturdu ama bir yerde yanlışlık var. Kırmızı ipuçlarına bak.',
                style: TextStyle(color: AppColors.terracotta),
              ),
            ),
        ],
        const SizedBox(height: 14),
        const Text(
          'İpuçları',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.coffee,
          ),
        ),
        const SizedBox(height: 6),
        for (final c in _p.clues) _clue(c),
      ],
    );
  }

  Widget _seat(int s) {
    final g = _guestAt(s);
    return GestureDetector(
      key: Key('seat-$s'),
      onTap: () => _tapSeat(s),
      child: Container(
        height: 74,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: g == null
              ? AppColors.paper
              : (_solved ? AppColors.sageLight : AppColors.latte),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _guest != null && g == null
                ? AppColors.espresso
                : AppColors.latte,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${s + 1}',
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
            const SizedBox(height: 2),
            Text(
              g == null ? '—' : _p.names[g],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _clue(SeatingClue c) {
    final broken = c.brokenBy(_seatOf, _p.size);
    final ok = !broken && _seatOf[c.a] >= 0 && (c.b < 0 || _seatOf[c.b] >= 0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            broken ? Icons.close : (ok ? Icons.check : Icons.circle_outlined),
            size: 18,
            color: broken
                ? AppColors.error
                : (ok ? AppColors.sageDark : AppColors.latte),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              c.text(_p.names),
              style: TextStyle(color: broken ? AppColors.error : AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
