import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/menu_item.dart';
import '../molecules/dish_feed_card_molecule.dart';

class DishFeedOrganism extends StatefulWidget {
  final List<MenuItem> items;
  final ValueChanged<MenuItem> onAddItem;

  const DishFeedOrganism({
    super.key,
    required this.items,
    required this.onAddItem,
  });

  @override
  State<DishFeedOrganism> createState() => _DishFeedOrganismState();
}

class _DishFeedOrganismState extends State<DishFeedOrganism> {
  final _controller = PageController();
  bool _isPaging = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _step(int direction) async {
    if (_isPaging || !_controller.hasClients) return;
    final current = _controller.page?.round() ?? _controller.initialPage;
    final next = current + direction;
    if (next < 0 || next >= widget.items.length) return;

    _isPaging = true;
    try {
      await _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _isPaging = false;
    }
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _step(event.scrollDelta.dy.sign.toInt());
    });
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.pageDown => 1,
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.pageUp => -1,
      _ => 0,
    };
    if (direction == 0) return KeyEventResult.ignored;
    if (event is KeyDownEvent) _step(direction);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const Center(child: Text('No dishes on the menu yet.'));
    }

    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: PageView.builder(
        controller: _controller,
        scrollDirection: Axis.vertical,
        itemCount: widget.items.length,
        itemBuilder: (context, index) {
          final item = widget.items[index];
          return Listener(
            key: ValueKey(item.id),
            behavior: HitTestBehavior.opaque,
            onPointerSignal: _onPointerSignal,
            child: DishFeedCardMolecule(
              item: item,
              onAddItem: () => widget.onAddItem(item),
            ),
          );
        },
      ),
    );
  }
}
