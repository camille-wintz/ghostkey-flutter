import 'dart:typed_data';

import '../client.dart';

/// The longest page the route takes, in characters.
const renderPdfMaxChars = 12 * 1024 * 1024;

/// POST /api/render/pdf — a print-ready page as a PDF file. The render service
/// runs no scripts and opens no network, so a page shows only what it carries.
/// 503 `render_unavailable` when it could not draw one.
Future<Uint8List> renderPdf(String html) async {
  final res = await apiFetch(
    '/api/render/pdf',
    method: 'POST',
    body: {'html': html},
    timeout: const Duration(seconds: 120),
  );
  return res.bodyBytes;
}
