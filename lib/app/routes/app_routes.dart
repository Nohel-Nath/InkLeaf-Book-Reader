final class Route {
  final String name;
  final String path;

  const Route({
    required this.name,
    required this.path,
  });
}

abstract class AppRoutes {
  AppRoutes._();

  static const Route splash = Route(name: 'splash', path: '/splash');
  static const Route login = Route(name: 'login', path: '/login');
  static const Route adminHome = Route(name: 'admin_home', path: '/admin');
  static const Route adminReview =
      Route(name: 'admin_review', path: '/admin/review');
  static const Route adminReports =
      Route(name: 'admin_reports', path: '/admin/reports');
  static const Route adminAddClassic =
      Route(name: 'admin_add_classic', path: '/admin/add-classic');
  static const Route adminAdded =
      Route(name: 'admin_added', path: '/admin/added');
  static const Route adminClassics =
      Route(name: 'admin_classics', path: '/admin/classics');
  static const Route adminEditClassic =
      Route(name: 'admin_edit_classic', path: '/admin/classics/edit');
  static const Route signup = Route(name: 'signup', path: '/signup');
  static const Route verifyEmail =
      Route(name: 'verify_email', path: '/verify-email');
  static const Route emailVerified =
      Route(name: 'email_verified', path: '/email-verified');
  static const Route forgotPassword =
      Route(name: 'forgot_password', path: '/forgot-password');
  static const Route resetCode = Route(name: 'reset_code', path: '/reset-code');
  static const Route setNewPassword =
      Route(name: 'set_new_password', path: '/set-new-password');
  static const Route passwordUpdated =
      Route(name: 'password_updated', path: '/password-updated');
  static const Route accountDeleted =
      Route(name: 'account_deleted', path: '/account-deleted');
  static const Route landing = Route(name: 'landing', path: '/landing');
  static const Route order = Route(name: 'order', path: '/order');
  static const Route home = Route(name: 'home', path: '/home');
  static const Route addBook = Route(name: 'add_book', path: '/add-book');
  static const Route uploading = Route(name: 'uploading', path: '/uploading');
  static const Route profile = Route(name: 'profile', path: '/profile');
  static const Route helpSupport =
      Route(name: 'help_support', path: '/help-support');
  static const Route privacyPolicy =
      Route(name: 'privacy_policy', path: '/privacy-policy');
  static const Route reader = Route(name: 'reader', path: '/reader/:bookId');
  static const Route guestReader =
      Route(name: 'guest_reader', path: '/guest-reader');
  static const Route readerPages =
      Route(name: 'reader_pages', path: '/reader-pages');
  static const Route readerSearch =
      Route(name: 'reader_search', path: '/reader-search');
  static const Route readerChats =
      Route(name: 'reader_chats', path: '/reader-chats');
  static const Route readerChat =
      Route(name: 'reader_chat', path: '/reader-chat');
  static const Route readerMarks =
      Route(name: 'reader_marks', path: '/reader-marks');
}
