import 'dart:io';
import 'dart:ui';
import 'package:contractor_app/utils/units_helper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../models/work.dart';
import '../models/daily_log.dart';
import 'package:whatsapp_share_plus/whatsapp_share_plus.dart';

class PdfService {
  static Future<void> shareWorkToWhatsApp(Work work, List<DailyLog> logs) async {
    final doc = PdfDocument();
    doc.pageSettings.size = PdfPageSize.a4;
    doc.pageSettings.margins.all = 30;
    final page = doc.pages.add();
    final g = page.graphics;

    final title = PdfStandardFont(PdfFontFamily.helvetica, 22, style: PdfFontStyle.bold);
    final head = PdfStandardFont(PdfFontFamily.helvetica, 14, style: PdfFontStyle.bold);
    final body = PdfStandardFont(PdfFontFamily.helvetica, 11);
    final dark = PdfSolidBrush(PdfColor(30, 58, 138));
    final black = PdfSolidBrush(PdfColor(0, 0, 0));

    double y = 0;
    g.drawString('WORK REPORT', title, brush: dark, bounds: Rect.fromLTWH(0, y, 500, 30));
    y += 30;
    g.drawString(work.name, PdfStandardFont(PdfFontFamily.helvetica, 16, style: PdfFontStyle.bold),
        brush: black, bounds: Rect.fromLTWH(0, y, 500, 22));
    y += 26;
    g.drawLine(PdfPen(PdfColor(30, 58, 138), width: 1.5), Offset(0, y), Offset(515, y));
    // g.drawLine(PdfPen(dark, 1.5), Offset(0, y), Offset(515, y));
    y += 12;

    void line(String k, String v) {
      g.drawString(k, body, brush: PdfSolidBrush(PdfColor(100, 116, 139)),
          bounds: Rect.fromLTWH(0, y, 200, 18));
      g.drawString(v, PdfStandardFont(PdfFontFamily.helvetica, 11, style: PdfFontStyle.bold),
          brush: black, bounds: Rect.fromLTWH(220, y, 295, 18));
      y += 20;
    }

    line('Work Site', work.name);
    line('Work Type', work.workType);
    line('Material', work.materialType);
    line('Length × Width', '${work.length} m × ${work.width} m');
    line('Area', '${(work.length * work.width).toStringAsFixed(2)} sqm');
    line('Status', work.status);
    line('Created', work.createdAt);
    y += 8;

    // Materials Section
    g.drawString('MATERIAL SUMMARY', head, brush: dark, bounds: Rect.fromLTWH(0, y, 500, 20));
    y += 24;
    line('Estimated Units', work.estimatedUnits.toStringAsFixed(2));
    line('Actual Used Units', work.actualUnits.toStringAsFixed(2));
    final diff = work.actualUnits - work.estimatedUnits;
    line('Difference', '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(2)}');
    y += 8;

    // Summary
    final totalWorkers = logs.fold<int>(0, (a, b) => a + b.workersCount);
    // MATERIALS — per-key estimated + actual
    g.drawString('MATERIAL SUMMARY', head, brush: dark, bounds: Rect.fromLTWH(0, y, 500, 20));
    y += 24;

    final est = UnitsHelper.decode(work.unitsData);
    final act = UnitsHelper.decode(work.actualUnitsData);
    final keys = UnitsHelper.keysFor(work.materialType);

    for (final k in keys) {
      final label = '${UnitsHelper.label(k)} (${UnitsHelper.unitName(k)})';
      final e = (est[k] ?? 0).toStringAsFixed(1);
      final a = (act[k] ?? 0).toStringAsFixed(1);
      final diff = ((act[k] ?? 0) - (est[k] ?? 0));
      line(label, 'Est: $e  |  Actual: $a  |  Diff: ${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)}');
    }
    y += 8;


    line('Total Days', logs.length.toString());
    line('Total Workers (cumulative)', totalWorkers.toString());
    y += 8;

    // Daily Logs
    g.drawString('DAILY WORK LOG', head, brush: dark, bounds: Rect.fromLTWH(0, y, 500, 20));
    y += 24;
    if (logs.isEmpty) {
      g.drawString('No daily logs recorded', body, brush: black, bounds: Rect.fromLTWH(0, y, 500, 18));
      y += 20;
    } else {
      for (final log in logs) {
        final d = DateTime.parse(log.date);
        final day = DateFormat('dd/MM/yyyy EEEE').format(d);
        g.drawString(day, body, brush: black, bounds: Rect.fromLTWH(0, y, 350, 18));
        g.drawString('${log.workersCount} workers',
            PdfStandardFont(PdfFontFamily.helvetica, 11, style: PdfFontStyle.bold),
            brush: black, bounds: Rect.fromLTWH(360, y, 155, 18));
        y += 18;
        if (y > 760) {
          y = 30;
          final newPage = doc.pages.add();
          // continue on same graphics? we simply keep drawing on new page
        }
      }
    }

    y += 20;
    g.drawString('Generated on ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
        PdfStandardFont(PdfFontFamily.helvetica, 9), brush: PdfSolidBrush(PdfColor(120, 120, 120)),
        bounds: Rect.fromLTWH(0, y, 500, 14));

    final bytes = await doc.save();
    doc.dispose();

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/WorkReport_${work.id}_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(bytes);

    await WhatsAppShare.share(
      text: 'Work Report - ${work.name}',
      files: [ShareFile.fromPath(file.path)],
    );

  }
}