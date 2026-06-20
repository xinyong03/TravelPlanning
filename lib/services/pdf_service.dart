import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfService {
  static Future<void> generateAndDownloadItinerary({
    required String title,
    required String location,
    required String dates,
    Map<String, dynamic>? tripDetails,
    required List<dynamic> itineraryDays,
  }) async {
    // Fetch fonts that support CJK characters
    final baseFont = await PdfGoogleFonts.notoSansSCRegular();
    final boldFont = await PdfGoogleFonts.notoSansSCBold();

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: baseFont,
        bold: boldFont,
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      fontSize: 28,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.teal800,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    '$location  •  $dates',
                    style: const pw.TextStyle(
                      fontSize: 16,
                      color: PdfColors.grey700,
                    ),
                  ),
                  if (tripDetails != null && tripDetails.containsKey('duration')) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${tripDetails['duration'] ?? ''} | Pace: ${tripDetails['pace'] ?? ''}',
                      style: const pw.TextStyle(
                        fontSize: 14,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                  pw.Divider(color: PdfColors.teal200, thickness: 2),
                  pw.SizedBox(height: 16),
                ],
              ),
            ),
            
            // Itinerary Days
            ...itineraryDays.map((dayData) {
              final dayName = dayData['day'] ?? 'Day X';
              final date = dayData['date'] ?? '';
              final dayTitle = dayData['title'] ?? '';
              final activities = dayData['activities'] ?? dayData['Activities'] ?? [];

              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(height: 16),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.teal50,
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                      border: pw.Border.all(color: PdfColors.teal200),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          '$dayName - $date',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.teal900,
                          ),
                        ),
                        pw.Text(
                          dayTitle,
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.teal700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  
                  // Activities
                  if (activities is List && activities.isNotEmpty)
                    ...activities.map((activity) {
                      final time = activity['time'] ?? '';
                      final actTitle = activity['title'] ?? '';
                      final desc = activity['desc'] ?? '';
                      
                      return pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 12, left: 12),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Container(
                              width: 50,
                              child: pw.Text(
                                time,
                                style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey800,
                                ),
                              ),
                            ),
                            pw.Expanded(
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    actTitle,
                                    style: pw.TextStyle(
                                      fontWeight: pw.FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (desc.toString().isNotEmpty) ...[
                                    pw.SizedBox(height: 2),
                                    pw.Text(
                                      desc,
                                      style: const pw.TextStyle(
                                        fontSize: 12,
                                        color: PdfColors.grey700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList()
                  else
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 12),
                      child: pw.Text('No activities planned.', style: const pw.TextStyle(color: PdfColors.grey600)),
                    ),
                  pw.SizedBox(height: 16),
                ],
              );
            }).toList(),
            
            // Footer
            pw.SizedBox(height: 32),
            pw.Divider(color: PdfColors.grey300),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Text(
                'Generated with AI Travel Planner',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey500),
              ),
            ),
          ];
        },
      ),
    );

    // Prompt user to save or print the PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: '${title.replaceAll(' ', '_')}_Itinerary.pdf',
    );
  }
}
