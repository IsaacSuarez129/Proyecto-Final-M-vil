import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class FileExportService {
  const FileExportService();

  // Usado por el ticket de venta.
  Future<File> saveAndSharePdf({
    required Uint8List bytes,
    required String fileName,
  }) {
    return saveAndShareFile(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/pdf',
    );
  }

  // Guarda el archivo en la carpeta temporal y abre el menú de compartir del
  // sistema (ver, guardar en Drive/Archivos, enviar...). No se conserva
  // porque se puede volver a generar.
  Future<File> saveAndShareFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        subject: fileName,
      ),
    );

    return file;
  }
}