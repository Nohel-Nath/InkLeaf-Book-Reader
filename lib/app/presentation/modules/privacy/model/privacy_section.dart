import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';

/// One topic of the Privacy Policy: a heading with an icon, and paragraphs.
class PrivacySection {
  final StrokeIcons icon;
  final String title;
  final List<String> paragraphs;

  const PrivacySection({
    required this.icon,
    required this.title,
    required this.paragraphs,
  });
}

const List<PrivacySection> privacySections = [
  PrivacySection(
    icon: StrokeIcons.user,
    title: 'What we collect',
    paragraphs: [
      'Your account: your email address and a password. The password is '
          'handled by our sign-in provider and we never see it.',
      'Your profile: the name and profile picture you choose to add.',
      'Your books: the PDFs you upload, the cover picture made from the '
          'first page, and your title for each book.',
      'Your reading: your place in each book, bookmarks, marks and drawings '
          'on pages, voice notes you record, and your chats with the AI.',
      'Reports and sharing: the books you send for review or share in '
          'Explore, and any report you send about an item.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.book,
    title: 'How we use it',
    paragraphs: [
      'We use your data only to run InkLeaf: to sign you in, keep your '
          'library and reading progress, show your marks and notes, answer '
          'your questions about a book, and review what is shared in Explore.',
      'InkLeaf has no advertising and no analytics or tracking tools.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.feather,
    title: 'Ask AI',
    paragraphs: [
      'When you ask a question about a book, the text of that book and your '
          'question are sent to Google\'s Gemini service to write an answer. '
          'This happens only when you use Ask AI.',
      'Answers come from an AI and can be wrong. Please do not put anything '
          'in a chat that you would not want processed this way.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.lock,
    title: 'Who can see your books',
    paragraphs: [
      'A book is private to you until you share it. A shared book is '
          'reviewed by our team and, once approved, can be seen by other '
          'readers in Explore. You can stop sharing at any time and the '
          'book becomes private again.',
      'Your marks, voice notes and chats are never shown to other readers. '
          'Our team may open a book that was shared or reported to review '
          'it.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.camera,
    title: 'Permissions',
    paragraphs: [
      'Camera: only to take a profile picture. Microphone: only to record '
          'voice notes. Choosing a picture from your gallery needs no '
          'permission. You can turn either off in your phone\'s Settings.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.file,
    title: 'Where it is stored',
    paragraphs: [
      'Your data is kept with our hosting provider, Supabase, and sent over '
          'encrypted connections. Books you have opened are also kept in '
          'your phone\'s cache so they open faster. A PDF you open from '
          'another app without signing in is read on your phone and is not '
          'uploaded.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.trash,
    title: 'Deleting your data',
    paragraphs: [
      'Choose Delete account on the Profile page. After you confirm with '
          'your password, your account, books, marks, voice notes, chats and '
          'profile are removed. This cannot be undone.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.shield,
    title: 'Children',
    paragraphs: [
      'InkLeaf is not meant for children under 13, and we do not knowingly '
          'collect their data.',
    ],
  ),
  PrivacySection(
    icon: StrokeIcons.clock,
    title: 'Changes to this policy',
    paragraphs: [
      'If we change how we handle your data, we will update this page and '
          'the date at the top.',
    ],
  ),
];
