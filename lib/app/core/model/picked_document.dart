/// A file the user chose on the device: where it is, what it is called and
/// how big it is.
class PickedDocument {
  final String name;
  final String path;
  final int sizeBytes;

  const PickedDocument({
    required this.name,
    required this.path,
    required this.sizeBytes,
  });
}
