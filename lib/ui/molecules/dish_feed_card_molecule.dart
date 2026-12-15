import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/price_tag_atom.dart';

class DishFeedCardMolecule extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onAddItem;

  const DishFeedCardMolecule({
    super.key,
    required this.item,
    required this.onAddItem,
  });

  @override
  Widget build(BuildContext context) {
    if (item.imageUrl.trim().isEmpty) return _panel();

    return Image.network(
      item.imageUrl,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      frameBuilder: (_, image, frame, _) =>
          _panel(frame == null ? null : image),
      errorBuilder: (_, _, _) => _panel(),
    );
  }

  Widget _panel([Widget? image]) {
    final hasPhoto = image != null;
    final foreground = hasPhoto ? Colors.white : AppColors.menuInk;
    final secondary = hasPhoto ? const Color(0xFFFFE5CD) : AppColors.menuMuted;

    return ColoredBox(
      color: AppColors.menuBorder,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null) ...[
            image,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE620140E)],
                  stops: [0.12, 0.72],
                ),
              ),
            ),
          ] else
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.menuSurface, AppColors.menuBorder],
                ),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 72, 24, 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      primary: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              item.name,
                              style: GoogleFonts.fraunces(
                                color: foreground,
                                fontSize: 38,
                                fontWeight: FontWeight.w600,
                                height: 1.04,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          PriceTagAtom(
                            price: item.price,
                            style: TextStyle(
                              color: secondary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (item.description.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              item.description,
                              maxLines: hasPhoto ? 3 : null,
                              overflow: hasPhoto ? TextOverflow.ellipsis : null,
                              style: TextStyle(color: secondary, height: 1.35),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: onAddItem,
                    style: FilledButton.styleFrom(
                      backgroundColor: hasPhoto
                          ? AppColors.menuSurface
                          : AppColors.menuInk,
                      foregroundColor: hasPhoto
                          ? AppColors.menuInk
                          : Colors.white,
                      minimumSize: const Size(0, 48),
                    ),
                    child: const Text('Order'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
