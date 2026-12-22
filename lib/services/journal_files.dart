import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Günlüğün cihazla dosya alışverişi: fotoğraf seçme, yedek kaydetme/açma.
/// Testlerde sahtesiyle değiştirilir. Vazgeçilirse null/false döner.
abstract interface class JournalFiles {
  Future<Uint8List?> pickPhoto();
  Future<bool> saveBackup(String fileName, Uint8List bytes);
  Future<Uint8List?> openBackup();
}

class DeviceJournalFiles implements JournalFiles {
  const DeviceJournalFiles();

  @override
  Future<Uint8List?> pickPhoto() async {
    // Tarayıcı deposu küçüktür; orada fotoğraf daha çok küçültülür.
    const side = kIsWeb ? 900.0 : 1600.0;
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: side,
      maxHeight: side,
      imageQuality: 82,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  @override
  Future<bool> saveBackup(String fileName, Uint8List bytes) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
      dialogTitle: 'Günlük yedeğini kaydet',
    );
    // Tarayıcı dosyayı doğrudan indirir ve konum bildirmeyebilir.
    return kIsWeb || uri != null;
  }

  @override
  Future<Uint8List?> openBackup() async {
    // Bazı Android dosya yöneticileri .json süzgecini tanımaz; dosyanın
    // gerçekten yedek olup olmadığı içeriğinden anlaşılır.
    final file = await FilePicker.pickFile(dialogTitle: 'Günlük yedeğini seç');
    return file?.readAsBytes();
  }
}
