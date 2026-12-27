import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/help/model/faq_item.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A question that opens to show its answer. The chevron turns to match.
class FaqTile extends StatefulWidget {
  final FaqItem item;

  const FaqTile({required this.item, super.key});

  @override
  State<FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<FaqTile> {
  final MutableState<bool> _open = MutableState<bool>(initialValue: false);

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StateBuilder<bool>(
      state: _open,
      builder: (context, open, _) => _buildTile(open),
    );
  }

  Widget _buildTile(bool open) {
    return Semantics(
      expanded: open,
      child: InkWell(
        onTap: () => _open.value = !open,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: dimen_16,
            vertical: dimen_14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(widget.item.question, style: listItemLabel),
                  ),
                  const SizedBox(width: dimen_10),
                  AnimatedRotation(
                    turns: open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const StrokeIcon(
                      StrokeIcons.chevronRight,
                      size: 18,
                      color: inkTertiary,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: open
                    ? Padding(
                        padding: const EdgeInsets.only(top: dimen_8),
                        child: Text(widget.item.answer, style: sheetLead),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
