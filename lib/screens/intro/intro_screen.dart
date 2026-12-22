import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/app_scene.dart';
import '../../widgets/coffee_cup.dart';

/// İlk açılışta bir kez gösterilen üç sayfalık karşılama. Üstteki fincan
/// her sayfada biraz daha dolar; seans boyunca dolan fincanın habercisi.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  static const _pages = [
    (
      scene: AppScene.window,
      title: 'Güne masada başla',
      text: 'Telefona uzanmadan önce 15 dakika. Kahven, defterin ve sen.',
    ),
    (
      scene: AppScene.puzzles,
      title: 'Zihnini yavaşça uyandır',
      text:
          'Küçük bir bulmaca, bir soru, birkaç sayfa kitap. '
          'İstersen hepsini kâğıtta yap.',
    ),
    (
      scene: AppScene.drawer,
      title: 'Sonra telefonu bırak',
      text: 'Seans bitince ekranla işin de biter. Gerisi senin günün.',
    ),
  ];

  final _controller = PageController();
  int _page = 0;

  bool get _last => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_last) return widget.onDone();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(_page + 1);
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                  child: Row(
                    children: [
                      CoffeeCup(fill: (_page + 1) / _pages.length, size: 48),
                      const Spacer(),
                      // Son sayfada yer tutar ama görünmez: düzen zıplamaz.
                      Visibility.maintain(
                        visible: !_last,
                        child: TextButton(
                          key: const Key('intro-skip'),
                          onPressed: widget.onDone,
                          child: const Text('Atla'),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (context, i) {
                      final p = _pages[i];
                      return Column(
                        children: [
                          Expanded(child: SceneImage(p.scene)),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.latte,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
                            child: Column(
                              children: [
                                Text(
                                  p.title,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  p.text,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.coffee,
                                    fontSize: 16,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('intro-next'),
                      onPressed: _next,
                      child: Text(_last ? 'Masaya otur' : 'Devam'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
