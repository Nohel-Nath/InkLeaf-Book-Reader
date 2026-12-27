/// One question and its answer on the Help & Support page.
class FaqItem {
  final String question;
  final String answer;

  const FaqItem({required this.question, required this.answer});

  /// Whether every word of [query] appears in the question or the answer.
  bool matches(String query) {
    final text = '$question $answer'.toLowerCase();
    return query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .every(text.contains);
  }
}

/// A titled group of questions.
class FaqSection {
  final String title;
  final List<FaqItem> items;

  const FaqSection({required this.title, required this.items});
}

const List<FaqSection> faqSections = [
  FaqSection(
    title: 'Getting started',
    items: [
      FaqItem(
        question: 'How do I add a book?',
        answer: 'Open Add book, choose a PDF and give it a title. InkLeaf '
            'uploads it and opens it in the Reader as soon as it is ready. '
            'Only one book can upload at a time.',
      ),
      FaqItem(
        question: 'Which files can I add?',
        answer: 'PDF files only, up to 50 MB each. A password-protected PDF '
            'asks for its password when you open it.',
      ),
      FaqItem(
        question: 'Can I open a PDF from another app?',
        answer: 'Yes. Use "Open with" InkLeaf from a file manager, a mail app '
            'or a browser (on Android you can also use Share). If you are '
            'signed in, the PDF is added to your library. If you are not, you '
            'can read it as a guest and nothing is uploaded.',
      ),
    ],
  ),
  FaqSection(
    title: 'Reading',
    items: [
      FaqItem(
        question: 'How do I change how pages turn?',
        answer: 'Go to Profile, then Reading, and switch Page turning between '
            'Swipe and Scroll. The Reader uses your choice from then on.',
      ),
      FaqItem(
        question: 'How do bookmarks and marks work?',
        answer: 'Bookmark a page with the ribbon, or mark a page by drawing '
            'on it. Everything you add for a book is collected on its Marks '
            'screen, where you can filter it and jump back to the page.',
      ),
      FaqItem(
        question: 'How do I record a voice note?',
        answer: 'Use the microphone in the Reader. The first time, allow '
            'microphone access when asked. Your recordings are saved with '
            'the book and can be played back from its Marks screen.',
      ),
      FaqItem(
        question: 'How do I ask questions about a book?',
        answer: 'Open the chat from the Reader and ask away. Each book has '
            'its own conversations, which you can revisit or delete. Answers '
            'come from an AI assistant and can be wrong, so check anything '
            'important against the book.',
      ),
      FaqItem(
        question: 'Why can I not find a word I know is in the book?',
        answer: 'Search reads the text of the PDF. A scanned book is made of '
            'pictures of pages and has no text to search. Try a shorter or '
            'differently spelled word as well.',
      ),
    ],
  ),
  FaqSection(
    title: 'Sharing and Explore',
    items: [
      FaqItem(
        question: 'How do I share a book with others?',
        answer: 'Open the options of a book in your library and choose to '
            'share it. It is sent for review first and appears in Explore '
            'once it is approved. You can stop sharing at any time and the '
            'book goes back to being private.',
      ),
      FaqItem(
        question: 'How do I report something in Explore?',
        answer: 'Open the report option on the item, pick a reason and send '
            'it. Our team looks at every report and removes items that '
            'should not be there.',
      ),
    ],
  ),
  FaqSection(
    title: 'Account and privacy',
    items: [
      FaqItem(
        question: 'How do I change my name or photo?',
        answer: 'Go to Profile and use Edit name or Change image under '
            'Account. A photo can be taken with the camera or picked from '
            'your gallery.',
      ),
      FaqItem(
        question: 'I forgot my password.',
        answer: 'On the Login screen choose Forgot password. We email you a '
            'code, and after you enter it you can set a new password.',
      ),
      FaqItem(
        question: 'How do I delete my account?',
        answer: 'Go to Profile and choose Delete account. You confirm with '
            'your password, then your books, marks, chats and account '
            'details are removed for good. This cannot be undone.',
      ),
      FaqItem(
        question: 'Which permissions does InkLeaf use?',
        answer: 'The camera, only to take a profile photo, and the '
            'microphone, only to record voice notes. Choosing a picture from '
            'your gallery needs no permission. You can change both in your '
            "phone's Settings.",
      ),
    ],
  ),
  FaqSection(
    title: 'Troubleshooting',
    items: [
      FaqItem(
        question: 'A book will not open or load.',
        answer: 'Check your internet connection and try again. Books you '
            'have opened before are kept on your phone, so reopening them is '
            'quicker. If a book keeps failing, delete it and add it again.',
      ),
      FaqItem(
        question: 'My upload failed.',
        answer: 'Make sure the file is a PDF under 50 MB and that your '
            'connection is steady, then upload it again. Keep the app open '
            'while it uploads.',
      ),
    ],
  ),
];
