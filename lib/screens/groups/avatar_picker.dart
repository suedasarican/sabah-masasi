import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/member_avatar.dart';

/// Avatar seçme penceresi. Kaydedilirse seçimi, vazgeçilirse null döndürür.
Future<Avatar?> pickAvatar(BuildContext context, Avatar current) =>
    showModalBottomSheet<Avatar>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.cream,
      builder: (_) => AvatarPicker(initial: current),
    );

class AvatarPicker extends StatefulWidget {
  const AvatarPicker({super.key, required this.initial});

  final Avatar initial;

  @override
  State<AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<AvatarPicker> {
  late Avatar _avatar = widget.initial;

  void _shuffle() {
    final random = Random();
    setState(
      () => _avatar = Avatar(
        random.nextInt(avatarAnimals.length),
        random.nextInt(avatarColors.length),
        random.nextInt(avatarCharms.length),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Masada kim olacaksın?',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          // Her değişiklikte avatar küçük bir zıplamayla yenilenir.
          SizedBox(
            height: 112,
            child: Center(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_avatar),
                tween: Tween(begin: 0.8, end: 1),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: MemberAvatar(
                  avatar: _avatar,
                  size: 100,
                  highlighted: true,
                ),
              ),
            ),
          ),
          Center(
            child: TextButton.icon(
              key: const Key('avatar-shuffle'),
              onPressed: _shuffle,
              icon: const Icon(Icons.casino_outlined),
              label: const Text('Şansıma ne çıkarsa'),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _section('Arkadaşın', [
                    for (final (i, emoji) in avatarAnimals.indexed)
                      _choice(
                        'animal-$i',
                        emoji,
                        selected: _avatar.animal == i,
                        next: _avatar.copyWith(animal: i),
                      ),
                  ]),
                  _section('Rengi', [
                    for (final (i, color) in avatarColors.indexed)
                      _choice(
                        'color-$i',
                        '',
                        label: 'Renk ${i + 1}',
                        color: color,
                        selected: _avatar.color == i,
                        next: _avatar.copyWith(color: i),
                      ),
                  ]),
                  _section('Süsü', [
                    for (final (i, emoji) in avatarCharms.indexed)
                      _choice(
                        'charm-$i',
                        i == 0 ? '–' : emoji,
                        label: i == 0 ? 'Süs yok' : null,
                        selected: _avatar.charm == i,
                        next: _avatar.copyWith(charm: i),
                      ),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('avatar-save'),
            onPressed: () => Navigator.pop(context, _avatar),
            child: const Text('Bu benim!'),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> choices) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.coffee,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: choices),
      ],
    ),
  );

  Widget _choice(
    String id,
    String text, {
    required bool selected,
    required Avatar next,
    Color color = AppColors.paper,
    String? label,
  }) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: Material(
      color: color,
      shape: CircleBorder(
        side: BorderSide(
          color: selected ? AppColors.terracotta : AppColors.foam,
          width: selected ? 3 : 1.5,
        ),
      ),
      child: InkWell(
        key: Key('avatar-$id'),
        customBorder: const CircleBorder(),
        onTap: () => setState(() => _avatar = next),
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Text(
              text,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 24, height: 1.15),
            ),
          ),
        ),
      ),
    ),
  );
}
