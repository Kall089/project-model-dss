import 'dart:convert';

import 'package:file_picker/file_picker.dart';

class TpsCsvFiles {
  static Future<({String name, String text})?> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    if (file == null) return null;
    if (!file.name.toLowerCase().endsWith('.csv')) {
      throw const FormatException('Pilih berkas dengan ekstensi .csv.');
    }
    final bytes = await file.readAsBytes();
    try {
      return (name: file.name, text: utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('Simpan ulang berkas sebagai CSV UTF-8.');
    }
  }

  static Future<void> save(String name, String text) async {
    await FilePicker.saveFile(
      fileName: name,
      bytes: utf8.encode(text),
      mimeType: 'text/csv',
    );
  }
}
