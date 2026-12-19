/// Form doğrulayıcıları. Hata yoksa null döner.
abstract final class Validators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Adını yazar mısın?';
    if (v.length < 2) return 'Ad en az 2 karakter olmalı.';
    if (v.length > 40) return 'Ad en fazla 40 karakter olabilir.';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'E-posta adresini yaz.';
    if (!_email.hasMatch(v)) return 'Geçerli bir e-posta adresi gir.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Şifreni yaz.';
    if (v.length < 6) return 'Şifre en az 6 karakter olmalı.';
    return null;
  }

  static String? Function(String?) confirmPassword(
    String Function() original,
  ) =>
      (value) => value != original() ? 'Şifreler eşleşmiyor.' : null;
}
