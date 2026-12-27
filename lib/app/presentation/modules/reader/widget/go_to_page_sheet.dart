import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/go_to_page_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Bottom sheet for jumping to a page: a big number box and a slider kept in
/// step. It closes with the chosen page number.
class GoToPageSheet extends StatefulWidget {
  final int currentPage;
  final int pageCount;

  const GoToPageSheet({
    required this.currentPage,
    required this.pageCount,
    super.key,
  });

  static Future<int?> show(
    BuildContext context, {
    required int currentPage,
    required int pageCount,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: scrimColor,
      builder: (_) =>
          GoToPageSheet(currentPage: currentPage, pageCount: pageCount),
    );
  }

  @override
  State<GoToPageSheet> createState() => _GoToPageSheetState();
}

class _GoToPageSheetState extends BaseState<GoToPageSheet> {
  late final GoToPageViewModel vm = factoryViewModel(
    () => GoToPageViewModel(
      initialPage: widget.currentPage,
      pageCount: widget.pageCount,
    ),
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
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: grabHandle,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const Text(
                  'Go to page',
                  textAlign: TextAlign.center,
                  style: dialogTitle,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Container(
                        width: 104,
                        height: 66,
                        decoration: BoxDecoration(
                          color: brandSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: TextField(
                            controller: vm.controller,
                            onChanged: vm.onTextChanged,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) =>
                                Navigator.of(context).pop(vm.page.value),
                            textAlign: TextAlign.center,
                            cursorColor: brandPrimary,
                            style: readerJumpNumber,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            decoration: const InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('of ${widget.pageCount}', style: readerJumpOf),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 4),
                  child: StateBuilder<int>(
                    state: vm.page,
                    builder: (context, page, _) => Slider(
                      value: page.toDouble(),
                      min: 1,
                      max: widget.pageCount.toDouble(),
                      activeColor: brandPrimary,
                      onChanged: vm.onSliderChanged,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('1', style: requestByline),
                      Text('${widget.pageCount}', style: requestByline),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                AuthButton(
                  label: 'Go to page',
                  onPressed: () => Navigator.of(context).pop(vm.page.value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
