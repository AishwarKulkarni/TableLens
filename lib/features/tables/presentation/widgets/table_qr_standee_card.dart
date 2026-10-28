import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/qr_standee_config.dart';
import '../../services/file_download_adapter.dart';
import '../../services/qr_export_service.dart';
import '../painters/qr_standee_painter.dart';

/// Table QR Standee Card widget displayed inside Admin Panel (/admin/tables).
/// Provides a preview of the printable standee and one-tap 300 DPI PNG export.
class TableQrStandeeCard extends StatefulWidget {
  final QrStandeeConfig config;
  final FileDownloadAdapter downloadAdapter;
  final VoidCallback? onDelete;
  final VoidCallback? onViewLiveMenu;
  final bool canDelete;

  const TableQrStandeeCard({
    super.key,
    required this.config,
    required this.downloadAdapter,
    this.onDelete,
    this.onViewLiveMenu,
    this.canDelete = false,
  });

  @override
  State<TableQrStandeeCard> createState() => _TableQrStandeeCardState();
}

class _TableQrStandeeCardState extends State<TableQrStandeeCard> {
  bool _isDownloading = false;
  bool _hasCopied = false;

  late final QrExportService _exportService;

  @override
  void initState() {
    super.initState();
    _exportService = QrExportService(downloader: widget.downloadAdapter);
  }

  Future<void> _handleDownload() async {
    setState(() => _isDownloading = true);
    try {
      await _exportService.downloadStandee(widget.config);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Downloaded Standee PNG for ${widget.config.tableBadgeText}'),
            backgroundColor: const Color(0xFF10B981),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download QR standee: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  Future<void> _handleCopyLink() async {
    await Clipboard.setData(ClipboardData(text: widget.config.canonicalUrl));
    setState(() => _hasCopied = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied link: ${widget.config.canonicalUrl}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _hasCopied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table Title Header with Delete button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.config.tableBadgeText,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (widget.onDelete != null)
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    color: widget.canDelete ? const Color(0xFFEF4444) : const Color(0xFF94A3B8),
                  ),
                  tooltip: widget.canDelete
                      ? 'Delete Table'
                      : 'Cannot delete table with order history',
                  onPressed: widget.canDelete ? widget.onDelete : null,
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Scaled Standee Preview
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: widget.config.aspectRatio,
              child: CustomPaint(
                painter: QrStandeePainter(config: widget.config),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Display Canonical URL with Copy Action
          InkWell(
            onTap: _handleCopyLink,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.config.displayUrlText,
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: Color(0xFF64748B),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _hasCopied ? Icons.check : Icons.copy,
                    size: 14,
                    color: _hasCopied ? const Color(0xFF10B981) : const Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Direct Live Menu Preview Button
          OutlinedButton.icon(
            onPressed: widget.onViewLiveMenu,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0F172A),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text(
              'View Live Menu',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),

          // Download PNG (300 DPI) Button
          ElevatedButton.icon(
            onPressed: _isDownloading ? null : _handleDownload,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1), // Indigo
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            icon: _isDownloading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(
              _isDownloading ? 'Generating...' : 'Download Standee PNG (300 DPI)',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

