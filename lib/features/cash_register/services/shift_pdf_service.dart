import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pvm/core/constants/app_constants.dart';
import 'package:pvm/core/utils/formatters.dart';
import 'package:pvm/features/cash_register/domain/entities/expense.dart';
import 'package:pvm/features/cash_register/domain/entities/shift_report.dart';

class ShiftPdfService {
  const ShiftPdfService();

  Future<Uint8List> generatePdf(ShiftReport report) async {
    final doc = pw.Document();
    final summary = report.summary;
    final difference = report.differenceCents;
    final differenceLabel = difference == 0
        ? 'Diferencia'
        : difference > 0
            ? 'Sobrante'
            : 'Faltante';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Text(
            AppConstants.appName.toUpperCase(),
            style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Corte de caja',
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Divider(thickness: 1),
          pw.SizedBox(height: 8),
          _infoRow('Cajero', report.cashierName),
          _infoRow('Apertura', Formatters.dateTime(report.openedAt)),
          _infoRow('Cierre', Formatters.dateTime(report.closedAt)),
          pw.SizedBox(height: 20),
          _sectionTitle('Resumen'),
          _amountRow('Saldo inicial', _money(summary.openingCents)),
          _amountRow(
            'Ventas (${summary.salesCount})',
            _money(summary.salesCents),
          ),
          _amountRow(
            'Gastos (${summary.expenses.length})',
            '- ${_money(summary.expensesCents)}',
          ),
          pw.Divider(color: PdfColors.grey400),
          _amountRow(
            'Efectivo esperado',
            _money(summary.expectedCents),
            bold: true,
          ),
          _amountRow(
            'Efectivo contado',
            _money(report.countedCents),
            bold: true,
          ),
          pw.Divider(color: PdfColors.grey400),
          _amountRow(differenceLabel, _money(difference.abs()), bold: true),
          pw.SizedBox(height: 20),
          _sectionTitle('Gastos del turno'),
          if (summary.expenses.isEmpty)
            pw.Text(
              'Sin gastos registrados.',
              style: const pw.TextStyle(fontSize: 11),
            )
          else
            _expensesTable(summary.expenses),
          pw.SizedBox(height: 24),
          pw.Text(
            'Generado el ${Formatters.dateTime(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _sectionTitle(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 70,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text(value, style: const pw.TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  pw.Widget _amountRow(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: 12,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [pw.Text(label, style: style), pw.Text(value, style: style)],
      ),
    );
  }

  pw.Widget _expensesTable(List<Expense> expenses) {
    pw.Widget cell(String text, {bool header = false, bool right = false}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: pw.Text(
          text,
          textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
          style: pw.TextStyle(
            fontSize: 10.5,
            fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(width: 0.5, color: PdfColors.grey400),
        bottom: pw.BorderSide(width: 0.5, color: PdfColors.grey400),
      ),
      columnWidths: {
        0: pw.FlexColumnWidth(3),
        1: pw.FlexColumnWidth(2),
        2: pw.FlexColumnWidth(1.4),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            cell('Concepto', header: true),
            cell('Fecha', header: true),
            cell('Monto', header: true, right: true),
          ],
        ),
        for (final expense in expenses)
          pw.TableRow(
            children: [
              cell(expense.concept),
              cell(Formatters.dateTime(expense.createdAt)),
              cell(_money(expense.amountCents), right: true),
            ],
          ),
      ],
    );
  }
}

String _money(int cents) => Formatters.currency(cents / 100);