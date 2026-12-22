import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/app_scene.dart';

/// Giriş ve kayıt ekranlarının ortak düzeni: üstte krem duvar önünde sahne,
/// altta masanın üzerine serilmiş gibi duran kâğıt form.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.scene,
    required this.title,
    required this.subtitle,
    required this.child,
    this.sceneShare = 0.4,
    this.showBack = false,
  });

  final AppScene scene;
  final String title;
  final String subtitle;
  final Widget child;

  /// Sahnenin ekran yüksekliğindeki payı.
  final double sceneShare;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final top = MediaQuery.paddingOf(context).top;
          // Klavye açılınca sahne küçülmesin diye ekranın kendi yüksekliği.
          final screen = MediaQuery.sizeOf(context).height;
          final sceneHeight = (screen * sceneShare).clamp(150.0, 380.0);
          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 480,
                  minHeight: box.maxHeight,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: top + 12),
                      Stack(
                        children: [
                          SizedBox(
                            height: sceneHeight,
                            width: double.infinity,
                            child: SceneImage(scene),
                          ),
                          if (showBack)
                            const Positioned(
                              left: 8,
                              top: 0,
                              child: BackButton(),
                            ),
                        ],
                      ),
                      Expanded(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.paper,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(32),
                            ),
                            border: Border(
                              top: BorderSide(color: AppColors.latte),
                            ),
                          ),
                          padding: EdgeInsets.fromLTRB(
                            24,
                            28,
                            24,
                            20 + MediaQuery.paddingOf(context).bottom,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                title,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 15,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 24),
                              child,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
