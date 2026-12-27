import 'package:inkleaf/app/core/model/picked_document.dart';

/// What the guest Reader needs to open: the PDF on the phone, and the route
/// Back goes to (Login for a guest, Home for a signed-in reader whose upload
/// could not start because there is no connection).
class GuestReaderArgs {
  final PickedDocument document;
  final String leaveToRouteName;

  const GuestReaderArgs({
    required this.document,
    required this.leaveToRouteName,
  });
}
