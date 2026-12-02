import 'package:flutter/material.dart';
import 'package:pvm/core/errors/app_exception.dart';
import 'package:pvm/core/theme/app_theme.dart';
import 'package:pvm/core/utils/formatters.dart';
import 'package:pvm/core/widgets/numeric_keypad.dart';
import 'package:pvm/features/cash_register/data/repositories/shift_repository.dart';
import 'package:pvm/features/cash_register/domain/entities/shift.dart';
import 'package:pvm/features/cash_register/domain/entities/shift_report.dart';
import 'package:pvm/features/cash_register/domain/entities/shift_summary.dart';
import 'package:pvm/features/cash_register/services/shift_csv_service.dart';
import 'package:pvm/features/cash_register/services/shift_pdf_service.dart';
import 'package:pvm/shared/services/file_export_service.dart';

class CloseShiftDialog extends StatefulWidget {
  const CloseShiftDialog({super.key, required this.shift});

  final Shift shift;

  @override
  State<CloseShiftDialog> createState() => _CloseShiftDialogState();
}

class _CloseShiftDialogState extends State<CloseShiftDialog> {
  final _repository = const ShiftRepository();
  final _pdfService = const ShiftPdfService();
  final _csvService = const ShiftCsvService();
  final _exportService = const FileExportService();

  ShiftSummary? _summary;
  bool _isLoading = true;
  bool _loadFailed = false;

  String _counted = '';
  bool _isClosing = false;
  String? _errorMessage;

  // Cuando no es null, el turno ya quedó cerrado y se muestra este texto.
  String? _closedText;

  // Datos del corte ya cerrado, para poder exportarlo.
  ShiftReport? _report;
  bool _isExporting = false;
  String? _exportError;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });

    try {
      final summary = await _repository.fetchSummary(widget.shift);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  // Efectivo contado en centavos, leído sin pasar por double.
  int get _countedCents {
    if (_counted.isEmpty) return 0;
    final parts = _counted.split('.');
    final pesos = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
    final decimals = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    return pesos * 100 + (int.tryParse(decimals) ?? 0);
  }

  void _onKey(String key) {
    if (_isClosing) return;

    setState(() {
      _errorMessage = null;

      if (key == 'backspace') {
        if (_counted.isNotEmpty) {
          _counted = _counted.substring(0, _counted.length - 1);
        }
        return;
      }
      if (key == '.') {
        if (_counted.contains('.')) return;
        _counted = _counted.isEmpty ? '0.' : '$_counted.';
        return;
      }

      if (_counted.length >= 9) return;
      final dot = _counted.indexOf('.');
      // Máximo 2 decimales.
      if (dot != -1 && _counted.length - dot > 2) return;
      _counted = _counted == '0' ? key : '$_counted$key';
    });
  }

  Future<void> _confirmAndClose() async {
    final summary = _summary;
    if (summary == null || _isClosing || _counted.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar turno'),
        content: const Text(
          'Ya no podrás registrar ventas ni gastos en este turno. '
          '¿Deseas cerrarlo?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cerrar turno'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _closeShift(summary);
  }

  Future<void> _closeShift(ShiftSummary summary) async {
    setState(() {
      _isClosing = true;
      _errorMessage = null;
    });

    final closedAt = DateTime.now();
    final countedCents = _countedCents;
    final text = summary.toText(
      cashierName: widget.shift.profile.name,
      openedAt: widget.shift.openedAt,
      closedAt: closedAt,
      countedCents: countedCents,
    );

    try {
      await _repository.closeShift(
        shiftId: widget.shift.id,
        countedAmount: countedCents / 100,
        closedAt: closedAt,
        summaryText: text,
      );
      if (!mounted) return;
      setState(() {
        _isClosing = false;
        _closedText = text;
        _report = ShiftReport(
          cashierName: widget.shift.profile.name,
          openedAt: widget.shift.openedAt,
          closedAt: closedAt,
          summary: summary,
          countedCents: countedCents,
        );
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _isClosing = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isClosing = false;
        _errorMessage = 'No se pudo cerrar el turno. Verifica tu conexión.';
      });
    }
  }

  // Genera el PDF o el CSV del corte y abre el menú de compartir.
  Future<void> _export({required bool asPdf}) async {
    final report = _report;
    if (report == null || _isExporting) return;

    setState(() {
      _isExporting = true;
      _exportError = null;
    });

    try {
      if (asPdf) {
        await _exportService.saveAndShareFile(
          bytes: await _pdfService.generatePdf(report),
          fileName: '${report.fileBaseName}.pdf',
          mimeType: 'application/pdf',
        );
      } else {
        await _exportService.saveAndShareFile(
          bytes: _csvService.generateCsv(report),
          fileName: '${report.fileBaseName}.csv',
          mimeType: 'text/csv',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _exportError = 'No se pudo exportar el corte.');
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Mientras se cierra o ya quedó cerrado, "atrás" no sale del diálogo.
      canPop: _closedText == null && !_isClosing,
      child: Dialog(
        backgroundColor: PosColors.background,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860, maxHeight: 640),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _closedText == null
                ? _buildOpenView()
                : _buildClosedView(_closedText!),
          ),
        ),
      ),
    );
  }

  Widget _buildOpenView() {
    final summary = _summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Corte de caja',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const Spacer(),
            IconButton(
              onPressed:
                  _isClosing ? null : () => Navigator.of(context).pop(false),
              icon: const Icon(Icons.close),
              tooltip: 'Cerrar',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : (_loadFailed || summary == null)
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('No se pudo cargar el resumen del turno.'),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _loadSummary,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : _buildBody(summary),
        ),
      ],
    );
  }

  Widget _buildBody(ShiftSummary summary) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: _SummaryPanel(summary: summary),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(child: _buildCountPanel(summary, expandKeypad: true)),
            ],
          );
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              _SummaryPanel(summary: summary),
              const SizedBox(height: 16),
              _buildCountPanel(summary, expandKeypad: false),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCountPanel(ShiftSummary summary, {required bool expandKeypad}) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final difference = _countedCents - summary.expectedCents;

    final String differenceText;
    Color differenceColor = PosColors.paymentText;
    if (_counted.isEmpty) {
      differenceText = 'Cuenta el efectivo de la caja e ingrésalo';
      differenceColor = PosColors.fieldLabel;
    } else if (difference == 0) {
      differenceText = 'Caja cuadrada';
    } else if (difference > 0) {
      differenceText = 'Sobrante: ${_money(difference)}';
    } else {
      differenceText = 'Faltante: ${_money(-difference)}';
      differenceColor = PosColors.changeText;
    }

    final keypad = NumericKeypad(onKeyPressed: _onKey, showDot: true);

    return Column(
      mainAxisSize: expandKeypad ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Efectivo contado',
          style: textTheme.bodyLarge?.copyWith(color: PosColors.fieldLabel),
        ),
        const SizedBox(height: 6),
        Container(
          height: 60,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PosColors.keyBorder),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _money(_countedCents),
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: PosColors.paymentText,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          differenceText,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(
            color: differenceColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error),
          ),
        ],
        const SizedBox(height: 10),
        if (expandKeypad)
          Expanded(child: keypad)
        else
          SizedBox(height: 280, child: keypad),
        const SizedBox(height: 12),
        SizedBox(
          height: 56,
          child: FilledButton(
            onPressed:
                (_counted.isEmpty || _isClosing) ? null : _confirmAndClose,
            child: _isClosing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Cerrar turno'),
          ),
        ),
      ],
    );
  }

  // Vista que aparece cuando el turno ya se cerró: texto del corte,
  // botones para exportarlo y botón "Listo".
  Widget _buildClosedView(String text) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.check_circle, color: PosColors.charge, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Turno cerrado',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PosColors.keyBorder),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                text,
                style: const TextStyle(fontSize: 15, height: 1.4),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Exportar corte',
          style: textTheme.bodyLarge?.copyWith(color: PosColors.fieldLabel),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: FilledButton.tonalIcon(
                  onPressed: _isExporting ? null : () => _export(asPdf: true),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: FilledButton.tonalIcon(
                  onPressed: _isExporting ? null : () => _export(asPdf: false),
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('CSV'),
                ),
              ),
            ),
          ],
        ),
        if (_exportError != null) ...[
          const SizedBox(height: 8),
          Text(
            _exportError!,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 56,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Listo'),
          ),
        ),
      ],
    );
  }
}

// Resumen del turno: lo que debería haber en caja y la lista de gastos.
class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.summary});

  final ShiftSummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PosColors.keyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _summaryRow('Saldo inicial', _money(summary.openingCents)),
          _summaryRow(
            'Ventas (${summary.salesCount})',
            _money(summary.salesCents),
          ),
          _summaryRow(
            'Gastos (${summary.expenses.length})',
            '- ${_money(summary.expensesCents)}',
          ),
          const Divider(height: 24),
          _summaryRow(
            'Efectivo esperado',
            _money(summary.expectedCents),
            bold: true,
          ),
          if (summary.expenses.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Gastos del turno',
              style: textTheme.titleSmall?.copyWith(color: PosColors.fieldLabel),
            ),
            const SizedBox(height: 6),
            for (final expense in summary.expenses)
              _summaryRow(
                expense.concept,
                _money(expense.amountCents),
                small: true,
              ),
          ],
        ],
      ),
    );
  }
}

Widget _summaryRow(
  String label,
  String value, {
  bool bold = false,
  bool small = false,
}) {
  final style = TextStyle(
    fontSize: small ? 14 : 17,
    fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
  );

  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        const SizedBox(width: 12),
        Text(value, style: style.copyWith(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

String _money(int cents) => Formatters.currency(cents / 100);