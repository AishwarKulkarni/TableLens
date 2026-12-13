import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../application/menu_cubit.dart';
import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../molecules/search_bar_molecule.dart';
import '../organisms/menu_booklet_organism.dart';

class MenuSearchPage extends StatefulWidget {
  final String? tenantId;
  final ValueChanged<MenuItem> onAdd;

  const MenuSearchPage({
    super.key,
    required this.tenantId,
    required this.onAdd,
  });

  @override
  State<MenuSearchPage> createState() => _MenuSearchPageState();
}

class _MenuSearchPageState extends State<MenuSearchPage> {
  final _searchController = TextEditingController();
  final _bookletController = ScrollController(keepScrollOffset: false);
  bool _hasActiveCategory = false;

  @override
  void dispose() {
    _searchController.dispose();
    _bookletController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_bookletController.hasClients) {
      _bookletController.jumpTo(0);
    }
  }

  void _updateQuery(String query) {
    _scrollToTop();
    context.read<MenuCubit>().updateSearchQuery(query);
  }

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuCubit>().state;
    return Scaffold(
      backgroundColor: AppColors.menuSurface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowLeft01,
                          color: AppColors.menuInk,
                          matchTextDirection: true,
                        ),
                      ),
                      Expanded(
                        child: SearchBarMolecule(
                          controller: _searchController,
                          onChanged: _updateQuery,
                          onClear: () {
                            _searchController.clear();
                            _updateQuery('');
                          },
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child:
                            menu.tenantId == widget.tenantId &&
                                _hasActiveCategory &&
                                menu.allItems.isNotEmpty &&
                                menu.searchQuery.trim().isEmpty
                            ? IconButton(
                                tooltip: 'Back to contents',
                                onPressed: _scrollToTop,
                                icon: const HugeIcon(
                                  icon: HugeIcons.strokeRoundedArrowUp01,
                                  color: AppColors.menuInk,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: menu.tenantId == widget.tenantId
                      ? _searchView(menu)
                      : const Center(child: Text('The menu has changed.')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _searchView(MenuState menu) {
    final hasQuery = menu.searchQuery.trim().isNotEmpty;
    final matchingItems = hasQuery ? menu.filteredItems.toSet() : null;
    final sections = <MenuSection>[];
    for (final section in menu.sections) {
      final items = matchingItems == null
          ? section.items
          : section.items.where(matchingItems.contains).toList();
      if (items.isNotEmpty) {
        sections.add((
          categoryId: section.categoryId,
          name: section.name,
          items: items,
        ));
      }
    }

    return MenuBookletOrganism(
      title: menu.restaurant?.name ?? 'Menu',
      sections: sections,
      showContents: !hasQuery,
      emptyMessage: hasQuery
          ? 'No dishes match your search.'
          : 'No dishes on the menu yet.',
      controller: _bookletController,
      onCategoryChanged: (index) {
        final hasActiveCategory = index >= 1;
        if (_hasActiveCategory != hasActiveCategory) {
          setState(() => _hasActiveCategory = hasActiveCategory);
        }
      },
      onAdd: widget.onAdd,
    );
  }
}
