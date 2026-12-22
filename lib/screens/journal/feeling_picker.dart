import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/journal_entry.dart';

/// Yuvarlak duygu düğmesi; seçiliyken adaçayı halka içinde.
class FeelingButton extends StatelessWidget {
  const FeelingButton({
    super.key,
    required this.feeling,
    required this.selected,
    required this.onTap,
  });

  final Feeling feeling;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: feeling.label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.sageLight : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppColors.sage : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Text(
                  feeling.emoji,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 25),
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  feeling.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.ink,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
