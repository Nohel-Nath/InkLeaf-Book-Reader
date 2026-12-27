import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/review_request_item.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/reject_request_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/option_tile.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// What the admin chose when rejecting a request.
class RejectDecision {
  final String reason;
  final String message;

  const RejectDecision({required this.reason, required this.message});
}

/// Bottom sheet for rejecting a sharing request: a reason, an optional
/// message to the reader and the Reject button. It closes with the
/// [RejectDecision], or null if the admin dismissed it.
class RejectRequestSheet extends StatefulWidget {
  final ReviewRequestItem request;

  const RejectRequestSheet({required this.request, super.key});

  /// Opens the sheet over the current screen.
  static Future<RejectDecision?> show(
    BuildContext context,
    ReviewRequestItem request,
  ) {
    return showModalBottomSheet<RejectDecision>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: scrimColor,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      builder: (_) => RejectRequestSheet(request: request),
    );
  }

  @override
  State<RejectRequestSheet> createState() => _RejectRequestSheetState();
}

class _RejectRequestSheetState extends BaseState<RejectRequestSheet> {
  late final RejectRequestViewModel vm = factoryViewModel(
    RejectRequestViewModel.new,
  );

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
                const Text('Reject this request?', style: dialogTitle),
                const SizedBox(height: dimen_4),
                Text(
                  '${widget.request.title}, sent by ${widget.request.sharer}',
                  style: sheetLead,
                ),
                const SizedBox(height: dimen_10),
                StateBuilder<int>(
                  state: vm.selectedReason,
                  builder: (context, selected, _) {
                    return Column(
                      children: [
                        for (var i = 0;
                            i < RejectRequestViewModel.reasons.length;
                            i++)
                          OptionTile(
                            label: RejectRequestViewModel.reasons[i],
                            selected: selected == i,
                            onTap: () => vm.selectReason(i),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: dimen_12),
                _MessageField(vm: vm),
                const SizedBox(height: dimen_16),
                AuthButton(
                  label: 'Reject request',
                  isDanger: true,
                  onPressed: () => Navigator.of(context).pop(
                    RejectDecision(
                      reason: RejectRequestViewModel
                          .reasons[vm.selectedReason.value],
                      message: vm.message.text,
                    ),
                  ),
                ),
                const SizedBox(height: dimen_12),
                const Text(
                  'The book goes back to private, and the reader sees the '
                  'reason in their library.',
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

/// Multi-line box for the optional message to the reader.
class _MessageField extends StatelessWidget {
  final RejectRequestViewModel vm;

  const _MessageField({required this.vm});

  @override
  Widget build(BuildContext context) {
    return StateBuilder<bool>(
      state: vm.isMessageFocused,
      builder: (context, focused, child) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(dimen_16),
            border: Border.all(
              color: focused ? brandAccent : lineColor,
              width: 1.5,
            ),
          ),
          child: child,
        );
      },
      child: TextField(
        controller: vm.message,
        focusNode: vm.messageFocus,
        minLines: 3,
        maxLines: 5,
        cursorColor: brandPrimary,
        style: textAreaInput,
        decoration: const InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: dimen_14,
            vertical: dimen_12,
          ),
          hintText: 'Message to the reader (optional)',
          hintStyle: textAreaPlaceholder,
        ),
      ),
    );
  }
}
