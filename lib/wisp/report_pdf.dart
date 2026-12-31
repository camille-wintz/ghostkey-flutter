import '../server/render/api.dart';
import '../share/file_name.dart';
import '../share/print_page.dart';
import '../share/share_file.dart';

/// A report to print: what it is called, its words, and a picture above them
/// when it has one.
class ReportPdf {
  const ReportPdf({
    required this.bookTitle,
    required this.name,
    required this.markdown,
    this.figure,
    this.chapterPages = false,
  });
  final String bookTitle;
  final String name;
  final String markdown;
  final String? figure;

  /// Every heading on a page of its own.
  final bool chapterPages;
}

/// Make the PDF and hand it to the phone's share sheet.
Future<void> shareReportPdf(ReportPdf report) async {
  final bytes = await renderPdf(
    printPage(
      title: report.bookTitle,
      subtitle: report.name,
      markdown: report.markdown,
      figure: report.figure,
      chapterPages: report.chapterPages,
    ),
  );
  await shareFile(bytes, name: safeFileName('${report.bookTitle} — ${report.name}.pdf'), mimeType: 'application/pdf');
}
