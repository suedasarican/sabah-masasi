import 'package:material_ui/material_ui.dart';

/// Karşılama ve giriş ekranlarındaki büyük sahneler (`assets/scenes/`).
/// Zeminleri tam olarak `AppColors.cream` olduğu için sayfaya karışırlar.
enum AppScene {
  window('Pencere önünde kahve, defter ve kitaplar'),
  puzzles('Masada bulmaca kâğıtları, kahve ve simit'),
  drawer('Telefon çekmecede, masada kitap ve vazo');

  const AppScene(this.label);
  final String label;

  String get asset => 'assets/scenes/$name.webp';
}

/// Sahneyi alt kenara yaslar; masa ayakları altındaki alana oturur.
class SceneImage extends StatelessWidget {
  const SceneImage(this.scene, {super.key});

  final AppScene scene;

  @override
  Widget build(BuildContext context) => Image.asset(
    scene.asset,
    fit: BoxFit.contain,
    alignment: Alignment.bottomCenter,
    semanticLabel: scene.label,
  );
}
