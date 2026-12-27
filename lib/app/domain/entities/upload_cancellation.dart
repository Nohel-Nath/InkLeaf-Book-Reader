/// Lets the caller of an upload ask it to stop. The upload checks it between
/// steps and, if it was cancelled, removes what it had already created.
class UploadCancellation {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() => _isCancelled = true;
}
