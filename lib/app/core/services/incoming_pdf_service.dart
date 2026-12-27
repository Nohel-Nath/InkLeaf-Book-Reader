import 'package:flutter/services.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';

/// Receives a PDF that another app opened with InkLeaf ("Open with"). The
/// native side has already copied it into the cache.
class IncomingPdfService {
  IncomingPdfService._internal();

  static final IncomingPdfService _instance = IncomingPdfService._internal();

  factory IncomingPdfService() => _instance;

  static const MethodChannel _channel =
      MethodChannel('com.cookietech.book/open_with');

  PickedDocument? _pending;

  /// Called when a file arrives while the app is running.
  VoidCallback? onFileArrived;

  /// Why the last file could not be opened (too large, unreadable), until
  /// someone shows it to the user.
  String? _pendingProblem;

  bool get hasPending => _pending != null || _pendingProblem != null;

  /// Returns the waiting error message and forgets it.
  String? takeProblem() {
    final problem = _pendingProblem;
    _pendingProblem = null;
    return problem;
  }

  /// Returns the waiting file and forgets it.
  PickedDocument? takePending() {
    final file = _pending;
    _pending = null;
    return file;
  }

  /// Starts listening, and picks up the file the app was launched with.
  Future<void> start() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onFile') _accept(call.arguments);
      if (call.method == 'onError') _reject(call.arguments);
    });
    try {
      _accept(await _channel.invokeMethod<Object?>('getInitialFile'));
    } on PlatformException catch (e) {
      if (e.code == 'copy_failed') _reject(e.message);
      // Otherwise no file was opened with the app.
    } on MissingPluginException {
      // Platform without the native side (web, desktop).
    }
  }

  void _accept(Object? raw) {
    if (raw is! Map) return;
    final path = raw['path'];
    final name = raw['name'];
    final size = raw['size'];
    if (path is! String || name is! String || size is! num) return;
    _pending = PickedDocument(name: name, path: path, sizeBytes: size.toInt());
    onFileArrived?.call();
  }

  void _reject(Object? message) {
    _pendingProblem = message is String ? message : 'Could not open that file';
    onFileArrived?.call();
  }
}
