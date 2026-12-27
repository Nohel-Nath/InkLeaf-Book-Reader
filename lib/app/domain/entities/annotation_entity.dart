/// The kinds of mark a reader can put on a page.
enum AnnotationType {
  highlight('highlight'),
  underline('underline'),
  strike('strike'),
  pen('pen'),
  marker('marker'),
  line('line'),
  arrow('arrow'),
  rect('rect'),
  circle('circle'),
  textbox('textbox'),
  note('note');

  /// The value stored in the `type` column.
  final String value;

  const AnnotationType(this.value);

  static AnnotationType? fromValue(String? value) {
    for (final type in values) {
      if (type.value == value) return type;
    }
    return null;
  }
}

/// A position on a page, from 0 to 1 across and down the page, so a mark stays
/// in the right place at any zoom and on any screen.
class InkPoint {
  final double x;
  final double y;

  const InkPoint(this.x, this.y);
}

/// Whether a mark has reached the database. Only used on the phone.
enum AnnotationSync { saved, pending, failed }

/// One mark a reader made on a page of a book.
///
/// Every shape is a list of [points]: a pen or marker stroke has many, a line
/// or arrow two (start, end), a rectangle or circle two corners, and a note or
/// text box one (where it sits). A highlight, underline or strikethrough has
/// two corners (top left, bottom right) for each line of selected text, and
/// the selected words in [text].
class AnnotationEntity {
  /// The database id, or empty until the mark has been saved.
  final String id;

  /// Identifies the mark on this phone while its [id] may still change (a mark
  /// that is undone and redone gets a new id). Never saved.
  final int key;

  /// The page, starting at 1.
  final int page;
  final AnnotationType type;

  /// The colour as 0xRRGGBB.
  final int color;

  /// Line width in the units of the size slider (1 to 12).
  final double strokeWidth;

  /// 0 to 1.
  final double opacity;
  final List<InkPoint> points;

  /// The words of a note or text box.
  final String? text;
  final AnnotationSync sync;

  /// When the mark was made, or null when it is not known. The Marks screen
  /// lists the newest first.
  final DateTime? createdAt;

  const AnnotationEntity({
    required this.id,
    required this.page,
    required this.type,
    required this.color,
    required this.strokeWidth,
    required this.opacity,
    required this.points,
    this.key = 0,
    this.text,
    this.sync = AnnotationSync.saved,
    this.createdAt,
  });

  AnnotationEntity copyWith({
    String? id,
    int? key,
    List<InkPoint>? points,
    AnnotationSync? sync,
  }) {
    return AnnotationEntity(
      id: id ?? this.id,
      key: key ?? this.key,
      page: page,
      type: type,
      color: color,
      strokeWidth: strokeWidth,
      opacity: opacity,
      points: points ?? this.points,
      text: text,
      sync: sync ?? this.sync,
      createdAt: createdAt,
    );
  }
}