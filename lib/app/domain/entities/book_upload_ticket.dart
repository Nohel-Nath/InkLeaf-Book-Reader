/// The record created for a book that is being uploaded: its id, and where
/// in storage its file goes.
class BookUploadTicket {
  final String bookId;
  final String filePath;

  const BookUploadTicket({required this.bookId, required this.filePath});
}
