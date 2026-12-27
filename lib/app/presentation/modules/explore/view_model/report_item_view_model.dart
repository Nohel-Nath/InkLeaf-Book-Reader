import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/submit_report_use_case.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_item.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class ReportItemViewModel extends ViewModel {
  final ExploreItem item;

  ReportItemViewModel(this.item);

  static const List<String> reasons = [
    "It copies a published book or someone else's work",
    'Offensive or harmful content',
    'Wrong or broken file',
  ];

  final SubmitReportUseCase _submit = getIt<SubmitReportUseCase>();

  /// Index of the chosen reason in [reasons].
  late final MutableState<int> selectedReason =
      createMutableState<int>(initialValue: 0);

  /// Optional extra details.
  final TextEditingController details = TextEditingController();

  late final MutableState<bool> isSending =
      createMutableState<bool>(initialValue: false);

  /// Why sending failed, shown in the sheet.
  late final MutableState<String?> error =
      createMutableState<String?>(initialValue: null);

  void selectReason(int index) => selectedReason.value = index;

  /// Sends the report. Returns true on success; otherwise [error] says why.
  Future<bool> send() async {
    if (isSending.value) return false;
    isSending.value = true;
    error.value = null;
    try {
      final result = await _submit(
        bookId: item.id,
        reason: reasons[selectedReason.value],
        details: details.text,
      );
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          this.error.value = bookErrorMessage(error);
          return false;
      }
    } finally {
      isSending.value = false;
    }
  }

  @override
  void dispose() {
    details.dispose();
    super.dispose();
  }
}
