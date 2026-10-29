import 'package:flutter/material.dart';
import '../../../../core/domain/models/menu_category.dart';
import '../../../../core/domain/models/venue_theme.dart';

/// Horizontal scrollable category pill bar for fast section navigation.
class CategoryPillBar extends StatefulWidget {
  final List<MenuCategory> categories;
  final int activeIndex;
  final VenueTheme theme;
  final ValueChanged<int> onSelectCategory;

  const CategoryPillBar({
    super.key,
    required this.categories,
    required this.activeIndex,
    required this.theme,
    required this.onSelectCategory,
  });

  @override
  State<CategoryPillBar> createState() => _CategoryPillBarState();
}

class _CategoryPillBarState extends State<CategoryPillBar> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToIndex(int index, BuildContext itemContext) {
    widget.onSelectCategory(index);
    Scrollable.ensureVisible(
      itemContext,
      duration: const Duration(milliseconds: 250),
      alignment: 0.5, // Center in viewport
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.categories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 40,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        itemCount: widget.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = widget.categories[index];
          final isActive = index == widget.activeIndex;

          return Builder(
            builder: (itemContext) {
              return InkWell(
                onTap: () => _scrollToIndex(index, itemContext),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isActive ? widget.theme.primaryColor : Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive
                          ? widget.theme.primaryColor
                          : Colors.white.withOpacity(0.12),
                      width: 1.0,
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: widget.theme.primaryColor.withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      cat.name,
                      style: TextStyle(
                        color: isActive ? widget.theme.onPrimary : Colors.white70,
                        fontSize: 13,
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
