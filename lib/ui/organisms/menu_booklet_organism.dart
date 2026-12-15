import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../application/menu_cubit.dart';
import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';
import '../molecules/menu_booklet_item_molecule.dart';
import 'search_category_bar_organism.dart';

class MenuBookletOrganism extends StatefulWidget {
  final String title;
  final List<MenuSection> sections;
  final bool showContents;
  final String emptyMessage;
  final ScrollController controller;
  final ValueChanged<int> onCategoryChanged;
  final ValueChanged<MenuItem> onAdd;

  const MenuBookletOrganism({
    super.key,
    required this.title,
    required this.sections,
    required this.showContents,
    required this.emptyMessage,
    required this.controller,
    required this.onCategoryChanged,
    required this.onAdd,
  });

  @override
  State<MenuBookletOrganism> createState() => _MenuBookletOrganismState();
}

class _MenuBookletOrganismState extends State<MenuBookletOrganism> {
  final _categoryKeys = <String?, GlobalKey>{};
  int _selectedIndex = 0;
  bool _selectionUpdatePending = false;
  int _navigationRequest = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_scheduleSelectionUpdate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_scheduleSelectionUpdate);
    super.dispose();
  }

  void _scheduleSelectionUpdate() {
    if (_selectionUpdatePending) return;
    _selectionUpdatePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _selectionUpdatePending = false;
      if (!mounted || !widget.controller.hasClients) return;
      final position = widget.controller.position;
      if (!position.hasContentDimensions) return;

      var selected = 0;
      if (position.pixels > 1) {
        final sections = widget.sections;
        if (position.pixels >= position.maxScrollExtent - 1) {
          selected = sections.length;
        } else {
          for (var index = 0; index < sections.length; index++) {
            final offset = _sectionOffset(sections[index]);
            if (offset != null && offset <= position.pixels + 1) {
              selected = index + 1;
            }
          }
        }
      }
      if (selected != _selectedIndex) {
        setState(() => _selectedIndex = selected);
        widget.onCategoryChanged(selected);
      }
    });
  }

  Future<void> _selectCategory(int index) async {
    final request = ++_navigationRequest;
    final position = widget.controller.position;
    final section = index == 0 ? null : widget.sections[index - 1];
    final offset = section == null ? 0.0 : _sectionOffset(section);
    if (offset == null) return;

    final destination = offset.clamp(0.0, position.maxScrollExtent);
    await position.animateTo(
      destination,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    if (!mounted ||
        request != _navigationRequest ||
        !widget.controller.hasClients ||
        (position.pixels - destination).abs() > 1 ||
        section == null) {
      return;
    }

    // Lazy dish rows can refine the offsets of later sections during the jump.
    final updatedOffset = _sectionOffset(section);
    if (updatedOffset != null) {
      final updatedDestination = updatedOffset.clamp(
        0.0,
        position.maxScrollExtent,
      );
      if ((position.pixels - updatedDestination).abs() > 1) {
        position.jumpTo(updatedDestination);
      }
    }
  }

  double? _sectionOffset(MenuSection section) {
    final target = _categoryKey(section).currentContext?.findRenderObject();
    if (target == null || !target.attached) return null;
    return RenderAbstractViewport.maybeOf(target)
        ?.getOffsetToReveal(target, 0)
        .offset;
  }

  static const _headingStyle = TextStyle(
    fontFamily: AppTypography.headingFamily,
    color: AppColors.menuInk,
    fontSize: 28,
    fontWeight: FontWeight.w600,
  );

  GlobalKey _categoryKey(MenuSection section) =>
      _categoryKeys.putIfAbsent(section.categoryId, GlobalKey.new);

  @override
  Widget build(BuildContext context) {
    final sections = widget.sections;
    if (sections.isEmpty) {
      return Center(child: Text(widget.emptyMessage));
    }

    _scheduleSelectionUpdate();
    return Column(
      children: [
        SearchCategoryBarOrganism(
          categories: [for (final section in sections) section.name],
          selectedIndex: _selectedIndex.clamp(0, sections.length),
          onSelectCategory: _selectCategory,
        ),
        Expanded(child: _buildBooklet(sections)),
      ],
    );
  }

  Widget _buildBooklet(List<MenuSection> sections) {
    return Scrollbar(
      controller: widget.controller,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        controller: widget.controller,
        slivers: [
          if (widget.showContents)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: _headingStyle),
                    const SizedBox(height: 22),
                    const Text(
                      'Contents',
                      style: TextStyle(
                        color: AppColors.menuMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var index = 0; index < sections.length; index++)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(sections[index].name),
                        trailing: const HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowDown01,
                          size: 18,
                        ),
                        onTap: () => _selectCategory(index + 1),
                      ),
                  ],
                ),
              ),
            ),
          for (final section in sections) ...[
            SliverToBoxAdapter(
              child: Padding(
                key: _categoryKey(section),
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 4),
                child: Semantics(
                  header: true,
                  child: Text(section.name, style: _headingStyle),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverList.separated(
                itemCount: section.items.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.menuBorder),
                itemBuilder: (context, index) {
                  final item = section.items[index];
                  return MenuBookletItemMolecule(
                    item: item,
                    onAdd: () => widget.onAdd(item),
                  );
                },
              ),
            ),
          ],
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'You’ve reached the end',
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontFamily: AppTypography.headingFamily,
                  fontSize: 45,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
