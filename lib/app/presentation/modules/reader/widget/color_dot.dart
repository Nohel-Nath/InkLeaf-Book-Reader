import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// A round colour swatch. The chosen one is ringed in white and brand blue.
class ColorDot extends StatelessWidget {
  final Color color;
  final double size;
  final bool isSelected;
  final String semanticLabel;
  final VoidCallback? onTap;

  const ColorDot({
    required this.color,
    required this.isSelected,
    required this.semanticLabel,
    this.size = 24,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border:
                isSelected ? null : Border.all(color: const Color(0x0F000000)),
            boxShadow: isSelected
                ? const [
                    BoxShadow(color: brandPrimary, spreadRadius: 4),
                    BoxShadow(color: surfaceWhite, spreadRadius: 2),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}
