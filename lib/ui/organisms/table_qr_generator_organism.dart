import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/config/app_config.dart';
import '../../core/qr/qr_encoder.dart';
import '../../core/qr/qr_sheet_exporter.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../molecules/qr_table_card_molecule.dart';

enum _QrTableInputMode { range, custom }

class TableQrGeneratorOrganism extends StatefulWidget {
  final RestaurantProfile profile;
  final String? tenantSlug;
  final String? initialBaseUrl;
  final Future<void> Function(String htmlContent)? onPrintHtml;
  final Future<void> Function(String filename, String htmlContent)?
  onDownloadHtml;

  const TableQrGeneratorOrganism({
    super.key,
    required this.profile,
    this.tenantSlug,
    this.initialBaseUrl,
    this.onPrintHtml,
    this.onDownloadHtml,
  });

  @override
  State<TableQrGeneratorOrganism> createState() =>
      _TableQrGeneratorOrganismState();
}

class _TableQrGeneratorOrganismState extends State<TableQrGeneratorOrganism> {
  late final TextEditingController _baseUrlController;
  final TextEditingController _startController = TextEditingController(
    text: '${AppConfig.defaultFirstTable}',
  );
  final TextEditingController _endController = TextEditingController(
    text: '${AppConfig.defaultLastTable}',
  );
  final TextEditingController _customLabelsController = TextEditingController(
    text: 'A1, A2, Patio-1',
  );

  _QrTableInputMode _mode = _QrTableInputMode.range;
  QrErrorCorrectionLevel _ecLevel = QrErrorCorrectionLevel.medium;
  bool _isExporting = false;
  String? _exportFeedback;
  String? _exportError;

  @override
  void initState() {
    super.initState();
    _baseUrlController = TextEditingController(
      text: widget.initialBaseUrl ?? _defaultOriginUrl(),
    );
  }

  static String _defaultOriginUrl() {
    final uri = Uri.base;
    if ((uri.scheme == 'http' || uri.scheme == 'https') && uri.hasAuthority) {
      return uri.origin;
    }
    return 'https://tablelens.app';
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _startController.dispose();
    _endController.dispose();
    _customLabelsController.dispose();
    super.dispose();
  }

  (List<QrTableCardData>, String?) _buildCards() {
    try {
      final baseUrl = _baseUrlController.text.trim();
      if (baseUrl.isEmpty) {
        return (const [], 'Base URL cannot be empty.');
      }

      final labels = switch (_mode) {
        _QrTableInputMode.range => () {
          final start = int.tryParse(_startController.text.trim());
          final end = int.tryParse(_endController.text.trim());
          return QrTableLinkBuilder.parseTableLabels(
            startTable: start,
            endTable: end,
          );
        }(),
        _QrTableInputMode.custom => QrTableLinkBuilder.parseTableLabels(
          customLabels: _customLabelsController.text,
        ),
      };

      final cards = <QrTableCardData>[];
      for (final label in labels) {
        final url = QrTableLinkBuilder.buildTableUrl(
          baseUrl: baseUrl,
          tableLabel: label,
          tenantSlug: widget.tenantSlug,
        );
        final matrix = QrEncoder.encode(url, ecLevel: _ecLevel);
        cards.add(QrTableCardData(tableLabel: label, url: url, matrix: matrix));
      }
      return (cards, null);
    } on ArgumentError catch (e) {
      return (const [], e.message?.toString() ?? e.toString());
    } catch (e) {
      return (const [], e.toString());
    }
  }

  String _sheetFilename() {
    final slugSource =
        (widget.tenantSlug != null && widget.tenantSlug!.trim().isNotEmpty)
        ? widget.tenantSlug!.trim()
        : widget.profile.name.toLowerCase();
    final safeSlug = slugSource
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final prefix = safeSlug.isEmpty ? 'tablelens' : safeSlug;
    return '$prefix-table-qr-sheet.html';
  }

  Future<void> _handlePrint(List<QrTableCardData> cards) async {
    if (cards.isEmpty || _isExporting) return;
    setState(() {
      _isExporting = true;
      _exportError = null;
      _exportFeedback = null;
    });
    try {
      final html = QrSheetBuilder.buildPrintableHtml(
        profile: widget.profile,
        cards: cards,
      );
      if (widget.onPrintHtml != null) {
        await widget.onPrintHtml!(html);
      } else {
        await QrSheetExporter.printHtmlSheet(htmlContent: html);
      }
      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _exportFeedback =
            'Prepared printable sheet for ${cards.length} ${cards.length == 1 ? 'table' : 'tables'}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _exportError = e.toString();
      });
    }
  }

  Future<void> _handleDownload(List<QrTableCardData> cards) async {
    if (cards.isEmpty || _isExporting) return;
    setState(() {
      _isExporting = true;
      _exportError = null;
      _exportFeedback = null;
    });
    try {
      final html = QrSheetBuilder.buildPrintableHtml(
        profile: widget.profile,
        cards: cards,
      );
      final filename = _sheetFilename();
      if (widget.onDownloadHtml != null) {
        await widget.onDownloadHtml!(filename, html);
      } else {
        await QrSheetExporter.downloadHtmlSheet(
          filename: filename,
          htmlContent: html,
        );
      }
      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _exportFeedback = 'Downloaded $filename.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _exportError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final (cards, validationError) = _buildCards();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildConfigurationPanel(cards, validationError),
              const SizedBox(height: 20),
              if (validationError != null)
                _buildBanner(validationError, isError: true)
              else ...[
                if (_exportError != null) ...[
                  _buildBanner(_exportError!, isError: true),
                  const SizedBox(height: 12),
                ],
                if (_exportFeedback != null) ...[
                  _buildBanner(_exportFeedback!, isError: false),
                  const SizedBox(height: 12),
                ],
                _buildPreviewHeader(cards.length),
                const SizedBox(height: 12),
                _buildPreviewGrid(cards),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConfigurationPanel(
    List<QrTableCardData> cards,
    String? validationError,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.menuSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.menuBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.menuInk.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Table QR Code Generator',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.menuInk,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Generate scannable QR table cards linked directly to your restaurant menu.',
            style: TextStyle(fontSize: 13, color: AppColors.menuMuted),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('qr-base-url-field'),
            controller: _baseUrlController,
            onChanged: (_) => setState(() {
              _exportFeedback = null;
              _exportError = null;
            }),
            style: const TextStyle(color: AppColors.menuInk),
            decoration: InputDecoration(
              labelText: 'Menu Base URL',
              hintText: 'https://tablelens.app',
              labelStyle: const TextStyle(color: AppColors.menuMuted),
              hintStyle: const TextStyle(color: AppColors.menuMuted),
              filled: true,
              fillColor: AppColors.menuCanvas,
              prefixIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedLink01,
                color: AppColors.menuMuted,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.menuBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.menuBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.menuAccent,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChoiceChip(
                key: const Key('qr-mode-range'),
                label: const Text('Numeric Range'),
                selected: _mode == _QrTableInputMode.range,
                onSelected: (_) => setState(() {
                  _mode = _QrTableInputMode.range;
                  _exportFeedback = null;
                }),
                selectedColor: AppColors.menuAccent,
                backgroundColor: AppColors.menuCanvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _mode == _QrTableInputMode.range
                      ? Colors.white
                      : AppColors.menuMuted,
                ),
                side: BorderSide(
                  color: _mode == _QrTableInputMode.range
                      ? AppColors.menuAccent
                      : AppColors.menuBorder,
                ),
                showCheckmark: false,
              ),
              ChoiceChip(
                key: const Key('qr-mode-custom'),
                label: const Text('Custom Labels'),
                selected: _mode == _QrTableInputMode.custom,
                onSelected: (_) => setState(() {
                  _mode = _QrTableInputMode.custom;
                  _exportFeedback = null;
                }),
                selectedColor: AppColors.menuAccent,
                backgroundColor: AppColors.menuCanvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _mode == _QrTableInputMode.custom
                      ? Colors.white
                      : AppColors.menuMuted,
                ),
                side: BorderSide(
                  color: _mode == _QrTableInputMode.custom
                      ? AppColors.menuAccent
                      : AppColors.menuBorder,
                ),
                showCheckmark: false,
              ),
              const SizedBox(width: 8),
              DropdownButton<QrErrorCorrectionLevel>(
                key: const Key('qr-ec-level-dropdown'),
                icon: const HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowDown01,
                  color: AppColors.menuMuted,
                ),
                dropdownColor: AppColors.menuSurface,
                style: const TextStyle(
                  color: AppColors.menuInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                value: _ecLevel,
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _ecLevel = value;
                    });
                  }
                },
                items: const [
                  DropdownMenuItem(
                    value: QrErrorCorrectionLevel.low,
                    child: Text('EC: Low (7%)'),
                  ),
                  DropdownMenuItem(
                    value: QrErrorCorrectionLevel.medium,
                    child: Text('EC: Medium (15%)'),
                  ),
                  DropdownMenuItem(
                    value: QrErrorCorrectionLevel.quartile,
                    child: Text('EC: Quartile (25%)'),
                  ),
                  DropdownMenuItem(
                    value: QrErrorCorrectionLevel.high,
                    child: Text('EC: High (30%)'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_mode == _QrTableInputMode.range)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('qr-start-table-field'),
                    controller: _startController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {
                      _exportFeedback = null;
                    }),
                    style: const TextStyle(color: AppColors.menuInk),
                    decoration: InputDecoration(
                      labelText: 'Start Table',
                      labelStyle: const TextStyle(color: AppColors.menuMuted),
                      filled: true,
                      fillColor: AppColors.menuCanvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuAccent,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: const Key('qr-end-table-field'),
                    controller: _endController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {
                      _exportFeedback = null;
                    }),
                    style: const TextStyle(color: AppColors.menuInk),
                    decoration: InputDecoration(
                      labelText: 'End Table',
                      labelStyle: const TextStyle(color: AppColors.menuMuted),
                      filled: true,
                      fillColor: AppColors.menuCanvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuAccent,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            TextField(
              key: const Key('qr-custom-labels-field'),
              controller: _customLabelsController,
              maxLines: 2,
              onChanged: (_) => setState(() {
                _exportFeedback = null;
              }),
              style: const TextStyle(color: AppColors.menuInk),
              decoration: InputDecoration(
                labelText: 'Table Labels (comma or newline separated)',
                hintText: 'A1, A2, Patio-1',
                labelStyle: const TextStyle(color: AppColors.menuMuted),
                hintStyle: const TextStyle(color: AppColors.menuMuted),
                filled: true,
                fillColor: AppColors.menuCanvas,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.menuBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.menuBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppColors.menuAccent,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                key: const Key('qr-print-button'),
                onPressed:
                    (validationError != null || cards.isEmpty || _isExporting)
                    ? null
                    : () => _handlePrint(cards),
                icon: const HugeIcon(
                  icon: HugeIcons.strokeRoundedPrinter,
                  size: 18,
                ),
                label: const Text(
                  'Print QR Sheet',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.menuAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('qr-download-button'),
                onPressed:
                    (validationError != null || cards.isEmpty || _isExporting)
                    ? null
                    : () => _handleDownload(cards),
                icon: const HugeIcon(
                  icon: HugeIcons.strokeRoundedDownload01,
                  size: 18,
                ),
                label: const Text(
                  'Download QR Sheet',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.menuInk,
                  side: const BorderSide(color: AppColors.menuBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBanner(String message, {required bool isError}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFFEBEE) : const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError ? const Color(0xFFEF9A9A) : const Color(0xFFA5D6A7),
        ),
      ),
      child: Row(
        children: [
          HugeIcon(
            icon: isError
                ? HugeIcons.strokeRoundedAlertCircle
                : HugeIcons.strokeRoundedCheckmarkCircle02,
            color: isError ? const Color(0xFFC62828) : AppColors.success,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isError ? const Color(0xFFC62828) : AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Card Preview ($count ${count == 1 ? 'table' : 'tables'})',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.menuInk,
          ),
        ),
        Text(
          'ISO/IEC 18004 • EC ${_ecLevel.name.toUpperCase()}',
          style: const TextStyle(fontSize: 12, color: AppColors.menuMuted),
        ),
      ],
    );
  }

  Widget _buildPreviewGrid(List<QrTableCardData> cards) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 960
            ? 4
            : width >= 660
            ? 3
            : width >= 400
            ? 2
            : 1;
        const spacing = 14.0;
        final cardWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map((card) {
            return SizedBox(
              width: cardWidth,
              child: QrTableCardMolecule(
                profile: widget.profile,
                tableLabel: card.tableLabel,
                url: card.url,
                matrix: card.matrix,
                qrSize: columns == 1 ? 168 : 140,
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
