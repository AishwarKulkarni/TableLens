import 'package:flutter/material.dart';
import '../../../domain/models/restaurant_table.dart';
import '../../../domain/models/venue.dart';
import '../../../gateway/tablelens_gateway.dart';
import '../../../services/external_link_launcher.dart';
import '../../tablelens_gateway_scope.dart';
import '../../../../features/tables/domain/qr_standee_config.dart';
import '../../../../features/tables/presentation/widgets/table_qr_standee_card.dart';
import '../../../../features/tables/services/file_download_adapter.dart';
import '../../../../features/tables/services/qr_export_service.dart';
import '../../../../features/tables/services/universal_file_downloader.dart';

/// Table management screen for Admin Panel (/admin/tables).
/// Allows venue owners to create tables, view live previews, delete unused tables,
/// download individual 300 DPI PNG standees, and export all QRs into an A4 PDF sheet.
class AdminTablesScreen extends StatefulWidget {
  final FileDownloadAdapter downloadAdapter;
  final ExternalLinkLauncher linkLauncher;

  const AdminTablesScreen({
    super.key,
    this.downloadAdapter = const UniversalFileDownloadAdapter(),
    this.linkLauncher = const DefaultExternalLinkLauncher(),
  });

  @override
  State<AdminTablesScreen> createState() => _AdminTablesScreenState();
}

class _AdminTablesScreenState extends State<AdminTablesScreen> {
  bool _isLoading = true;
  bool _isExportingBatchPdf = false;
  String? _error;

  Venue? _venue;
  List<RestaurantTable> _tables = [];
  final Map<String, bool> _canDeleteTableMap = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadTablesData();
  }

  TableLensGateway? get _gateway => TableLensGatewayScope.maybeOf(context);

  String get _venueId => _venue?.id ?? _gateway?.authService.currentVenueId ?? 'v-demo-kitchen';
  String get _venueName => _venue?.name ?? 'Demo Kitchen';
  String get _venueSlug => _venue?.slug ?? 'demo-kitchen';

  Future<void> _loadTablesData() async {
    final gateway = _gateway;
    if (gateway == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final venue = await gateway.authService.getCurrentVenue();
      final tables = await gateway.tableRepository.getTables(_venueId);

      final deleteStatusMap = <String, bool>{};
      for (final table in tables) {
        final hasOrders = await gateway.tableRepository.hasOrderHistory(table.id);
        deleteStatusMap[table.id] = !hasOrders;
      }

      if (mounted) {
        setState(() {
          _venue = venue;
          _tables = tables;
          _canDeleteTableMap.clear();
          _canDeleteTableMap.addAll(deleteStatusMap);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showAddTableDialog() async {
    final gateway = _gateway;
    if (gateway == null) return;

    final nextNumber = await gateway.tableRepository.getNextTableNumber(_venueId);

    if (!mounted) return;

    final controller = TextEditingController(text: nextNumber.toString());
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Add New Table',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter table number. Auto-incremented to next available number by default.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Table Number',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.tag),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a table number';
                    }
                    final num = int.tryParse(value.trim());
                    if (num == null || num < 1) {
                      return 'Table number must be at least 1';
                    }
                    if (_tables.any((t) => t.tableNumber == num)) {
                      return 'Table $num already exists';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final parsedNumber = int.parse(controller.text.trim());
                  Navigator.of(dialogContext).pop();
                  await _createTable(parsedNumber);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
              ),
              child: const Text('Create Table'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createTable(int tableNumber) async {
    final gateway = _gateway;
    if (gateway == null) return;

    try {
      await gateway.tableRepository.createTable(
        venueId: _venueId,
        tableNumber: tableNumber,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Table $tableNumber created successfully'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
      await _loadTablesData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create table: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteTable(RestaurantTable table) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Delete Table ${table.tableNumber}?'),
          content: Text(
            'Are you sure you want to delete Table ${table.tableNumber}? '
            'This table currently has no historical orders.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFEF4444)),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteTable(table);
    }
  }

  Future<void> _deleteTable(RestaurantTable table) async {
    final gateway = _gateway;
    if (gateway == null) return;

    try {
      await gateway.tableRepository.deleteTable(table.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Table ${table.tableNumber} deleted'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
      await _loadTablesData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot delete table: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _handleExportBatchPdf() async {
    if (_tables.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tables to export. Add at least one table first.'),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
      return;
    }

    setState(() => _isExportingBatchPdf = true);

    try {
      final configs = _tables.map((table) {
        return QrStandeeConfig(
          venueName: _venueName,
          venueSlug: _venueSlug,
          tableNumber: table.tableNumber,
        );
      }).toList();

      final exportService = QrExportService(downloader: widget.downloadAdapter);
      await exportService.downloadBatchPdf(configs: configs, venueSlug: _venueSlug);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Exported all table QRs as PDF'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export batch PDF: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingBatchPdf = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Color(0xFFEF4444)),
              const SizedBox(height: 12),
              Text(
                'Error loading tables: $_error',
                style: const TextStyle(fontSize: 16, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadTablesData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Title and Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Table Management',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage dining tables, scannable QR standees, and export printable materials.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blueGrey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    // Export All QRs (PDF) button
                    OutlinedButton.icon(
                      onPressed: _isExportingBatchPdf ? null : _handleExportBatchPdf,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F172A),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: _isExportingBatchPdf
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: Text(
                        _isExportingBatchPdf ? 'Exporting...' : 'Export All QRs (PDF)',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),

                    // Add Table button
                    ElevatedButton.icon(
                      onPressed: _showAddTableDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text(
                        'Add Table',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Empty state or Table Cards Grid
            if (_tables.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.table_restaurant_outlined, size: 56, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 16),
                    const Text(
                      'No tables created yet',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Create your first physical dining table to generate scannable AR menu standees.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _showAddTableDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add First Table'),
                    ),
                  ],
                ),
              )
            else
              Wrap(
                spacing: 20,
                runSpacing: 20,
                children: _tables.map((table) {
                  final config = QrStandeeConfig(
                    venueName: _venueName,
                    venueSlug: _venueSlug,
                    tableNumber: table.tableNumber,
                  );

                  final canDelete = _canDeleteTableMap[table.id] ?? false;

                  return TableQrStandeeCard(
                    config: config,
                    downloadAdapter: widget.downloadAdapter,
                    canDelete: canDelete,
                    onDelete: () => _confirmDeleteTable(table),
                    onViewLiveMenu: () {
                      widget.linkLauncher.launchUrl(config.canonicalUrl);
                    },
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}
