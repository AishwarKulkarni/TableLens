import 'package:flutter/material.dart';

import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';

class SearchCategoryBarOrganism extends StatefulWidget {
  final List<String> categories;
  final int selectedIndex;
  final ValueChanged<int> onSelectCategory;

  const SearchCategoryBarOrganism({
    super.key,
    required this.categories,
    required this.selectedIndex,
    required this.onSelectCategory,
  });

  @override
  State<SearchCategoryBarOrganism> createState() => _SearchCategoryBarState();
}

class _SearchCategoryBarState extends State<SearchCategoryBarOrganism> {
  final _tabKeys = <int, GlobalKey>{};

  @override
  void didUpdateWidget(covariant SearchCategoryBarOrganism oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == widget.selectedIndex) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _tabKeys[widget.selectedIndex]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.5,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final labels = ['Contents', ...widget.categories];
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.menuBorder)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.only(end: 16),
        child: Row(
          children: [
            for (var index = 0; index < labels.length; index++)
              _filterTab(
                key: _tabKeys.putIfAbsent(index, GlobalKey.new),
                label: labels[index],
                selected: widget.selectedIndex == index,
                onPressed: () => widget.onSelectCategory(index),
              ),
          ],
        ),
      ),
    );
  }

  Widget _filterTab({
    Key? key,
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return Semantics(
      key: key,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              width: 2,
              color: selected ? AppColors.menuAccent : Colors.transparent,
            ),
          ),
        ),
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: selected ? AppColors.menuInk : AppColors.menuMuted,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            textStyle: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
