import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../atoms/app_colors.dart';

class TablePromptDialogOrganism extends StatelessWidget {
  final String initialTable;
  final List<String> tableLabels;

  const TablePromptDialogOrganism({
    super.key,
    required this.initialTable,
    required this.tableLabels,
  });

  @override
  Widget build(BuildContext context) {
    final labels = {
      ...tableLabels,
      if (initialTable.isNotEmpty) initialTable,
    }.toList();
    final selectedTable = initialTable.isEmpty ? null : initialTable;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 14, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Select your table',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.menuInk,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close table selector',
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.menuMuted,
                ),
                icon: const HugeIcon(
                  icon: HugeIcons.strokeRoundedCancel01,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
        if (selectedTable != null)
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(
              'Switching tables changes your Cart and Orders.',
              style: TextStyle(color: AppColors.menuMuted, fontSize: 13),
            ),
          ),
        Flexible(
          child: RadioGroup<String>(
            groupValue: selectedTable,
            onChanged: (value) {
              if (ModalRoute.isCurrentOf(context) == true) {
                Navigator.of(context).pop(value ?? selectedTable);
              }
            },
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              itemCount: labels.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                indent: 40,
                color: AppColors.menuBorder,
              ),
              itemBuilder: (context, index) {
                final label = labels[index];
                return RadioListTile<String>(
                  value: label,
                  toggleable: true,
                  title: Text(
                    'Table $label',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.menuInk,
                      fontWeight: label == selectedTable
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  tileColor: label == selectedTable
                      ? AppColors.menuCanvas
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  activeColor: AppColors.menuAccent,
                  radioScaleFactor: 0.85,
                  minTileHeight: 48,
                  horizontalTitleGap: 6,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                );
              },
            ),
          ),
        ),
      ],
    );
    return SafeArea(top: false, child: content);
  }
}
