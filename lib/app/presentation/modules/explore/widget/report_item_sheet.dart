import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_item.dart';
import 'package:inkleaf/app/presentation/modules/explore/view_model/report_item_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/option_tile.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Bottom sheet for reporting an item: a reason, optional details and the
/// Send report button. Closes with true once the report was sent.
class ReportItemSheet extends StatefulWidget {
  final ExploreItem item;

  const ReportItemSheet({required this.item, super.key});

  static Future<bool> show(BuildContext context, ExploreItem item) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: scrimColor,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      builder: (_) => ReportItemSheet(item: item),
    );
    return sent ?? false;
  }

  @override
  State<ReportItemSheet> createState() => _ReportItemSheetState();
}

class _ReportItemSheetState extends BaseState<ReportItemSheet> {
  late final ReportItemViewModel vm = factoryViewModel(
    () => ReportItemViewModel(widget.item),
  );

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final sent = await vm.send();
    if (!mounted) return;
    if (sent) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: surfaceWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              dimen_20,
              dimen_10,
              dimen_20,
              30,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: dimen_42,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: dimen_16),
                    decoration: BoxDecoration(
                      color: grabHandle,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const Text('Report this item', style: dialogTitle),
                const SizedBox(height: dimen_4),
                Text(widget.item.title, style: sheetLead),
                const SizedBox(height: dimen_10),
                StateBuilder<int>(
                  state: vm.selectedReason,
                  builder: (context, selected, _) => Column(
                    children: [
                      for (var i = 0;
                          i < ReportItemViewModel.reasons.length;
                          i++)
                        OptionTile(
                          label: ReportItemViewModel.reasons[i],
                          selected: selected == i,
                          onTap: () => vm.selectReason(i),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: dimen_12),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(dimen_16),
                    border: Border.all(color: lineColor, width: 1.5),
                  ),
                  child: TextField(
                    controller: vm.details,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 1000,
                    cursorColor: brandPrimary,
                    style: textAreaInput,
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      counterText: '',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: dimen_14,
                        vertical: dimen_12,
                      ),
                      hintText: 'Add details (optional)',
                      hintStyle: textAreaPlaceholder,
                    ),
                  ),
                ),
                StateBuilder<String?>(
                  state: vm.error,
                  builder: (context, message, _) => message == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: dimen_10),
                          child: Text(
                            message,
                            style: fieldHint.copyWith(color: dangerColor),
                          ),
                        ),
                ),
                const SizedBox(height: dimen_16),
                StateBuilder<bool>(
                  state: vm.isSending,
                  builder: (context, sending, _) => AuthButton(
                    label: 'Send report',
                    isLoading: sending,
                    onPressed: sending ? null : _send,
                  ),
                ),
                const SizedBox(height: dimen_12),
                const Text(
                  "The person who shared it won't see who reported it.",
                  textAlign: TextAlign.center,
                  style: fieldHint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
