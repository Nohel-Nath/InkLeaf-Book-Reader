import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:inkleaf/app/presentation/modules/admin/admin_add_classic_screen.dart';
import 'package:inkleaf/app/presentation/modules/admin/admin_added_screen.dart';
import 'package:inkleaf/app/presentation/modules/admin/admin_classic_books_screen.dart';
import 'package:inkleaf/app/presentation/modules/admin/admin_edit_classic_screen.dart';
import 'package:inkleaf/app/presentation/modules/admin/admin_home_screen.dart';
import 'package:inkleaf/app/presentation/modules/admin/admin_reports_screen.dart';
import 'package:inkleaf/app/presentation/modules/admin/admin_review_screen.dart';
import 'package:inkleaf/app/presentation/modules/privacy/privacy_policy_screen.dart';
import 'package:inkleaf/app/presentation/modules/help/help_support_screen.dart';
import 'package:inkleaf/app/presentation/modules/account_deleted/account_deleted_screen.dart';
import 'package:inkleaf/app/presentation/modules/login/login_screen.dart';
import 'package:inkleaf/app/presentation/modules/password_reset/forgot_password_screen.dart';
import 'package:inkleaf/app/presentation/modules/password_reset/reset_code_screen.dart';
import 'package:inkleaf/app/presentation/modules/password_reset/set_new_password_screen.dart';
import 'package:inkleaf/app/presentation/modules/password_update/password_updated_screen.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_chat_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_pages_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/guest_reader_screen.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/guest_reader_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_marks_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/reader_chat_screen.dart';
import 'package:inkleaf/app/presentation/modules/reader/reader_chats_screen.dart';
import 'package:inkleaf/app/presentation/modules/reader/reader_marks_screen.dart';
import 'package:inkleaf/app/presentation/modules/reader/reader_pages_screen.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_search_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/reader_screen.dart';
import 'package:inkleaf/app/presentation/modules/reader/reader_search_screen.dart';
import 'package:inkleaf/app/presentation/modules/signup/email_verified_screen.dart';
import 'package:inkleaf/app/presentation/modules/signup/signup_screen.dart';
import 'package:inkleaf/app/presentation/modules/signup/verify_email_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/core/base/screen_builder.dart';
import 'package:inkleaf/app/presentation/modules/main/main_shell_screen.dart';
import 'package:inkleaf/app/presentation/modules/order/order_screen.dart';
import 'package:inkleaf/app/presentation/modules/splash/splash_screen.dart';
import 'package:inkleaf/app/presentation/modules/upload/add_book_screen.dart';
import 'package:inkleaf/app/presentation/modules/upload/uploading_screen.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppRoutes.splash.path,
  observers: <NavigatorObserver>[ViewModelRouteObserver()],
  routes: <RouteBase>[
    ScreenBuilder<SplashScreen>(
      entrance: false,
      path: AppRoutes.splash.path,
      name: AppRoutes.splash.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const SplashScreen();
      },
    ),
    ScreenBuilder<AdminHomeScreen>(
      path: AppRoutes.adminHome.path,
      name: AppRoutes.adminHome.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const AdminHomeScreen();
      },
    ),
    ScreenBuilder<AdminReviewScreen>(
      path: AppRoutes.adminReview.path,
      name: AppRoutes.adminReview.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const AdminReviewScreen();
      },
    ),
    ScreenBuilder<AdminReportsScreen>(
      path: AppRoutes.adminReports.path,
      name: AppRoutes.adminReports.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const AdminReportsScreen();
      },
    ),
    ScreenBuilder<AdminAddClassicScreen>(
      path: AppRoutes.adminAddClassic.path,
      name: AppRoutes.adminAddClassic.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return AdminAddClassicScreen(
          request: state.extra as ReviewRequestEntity?,
        );
      },
    ),
    ScreenBuilder<AdminClassicBooksScreen>(
      path: AppRoutes.adminClassics.path,
      name: AppRoutes.adminClassics.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const AdminClassicBooksScreen();
      },
    ),
    ScreenBuilder<AdminEditClassicScreen>(
      path: AppRoutes.adminEditClassic.path,
      name: AppRoutes.adminEditClassic.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return AdminEditClassicScreen(book: state.extra! as ClassicBookEntity);
      },
    ),
    ScreenBuilder<AdminAddedScreen>(
      entrance: false,
      path: AppRoutes.adminAdded.path,
      name: AppRoutes.adminAdded.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return AdminAddedScreen(
            bookTitle: (state.extra as String?) ?? 'The book',);
      },
    ),
    ScreenBuilder<LoginScreen>(
      entrance: false,
      path: AppRoutes.login.path,
      name: AppRoutes.login.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const LoginScreen();
      },
    ),
    ScreenBuilder<SignupScreen>(
      entrance: false,
      path: AppRoutes.signup.path,
      name: AppRoutes.signup.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const SignupScreen();
      },
    ),
    ScreenBuilder<VerifyEmailScreen>(
      entrance: false,
      path: AppRoutes.verifyEmail.path,
      name: AppRoutes.verifyEmail.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return VerifyEmailScreen(email: (state.extra as String?) ?? '');
      },
    ),
    ScreenBuilder<EmailVerifiedScreen>(
      entrance: false,
      path: AppRoutes.emailVerified.path,
      name: AppRoutes.emailVerified.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const EmailVerifiedScreen();
      },
    ),
    ScreenBuilder<ForgotPasswordScreen>(
      entrance: false,
      path: AppRoutes.forgotPassword.path,
      name: AppRoutes.forgotPassword.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const ForgotPasswordScreen();
      },
    ),
    ScreenBuilder<ResetCodeScreen>(
      entrance: false,
      path: AppRoutes.resetCode.path,
      name: AppRoutes.resetCode.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return ResetCodeScreen(email: (state.extra as String?) ?? '');
      },
    ),
    ScreenBuilder<SetNewPasswordScreen>(
      entrance: false,
      path: AppRoutes.setNewPassword.path,
      name: AppRoutes.setNewPassword.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const SetNewPasswordScreen();
      },
    ),
    ScreenBuilder<AccountDeletedScreen>(
      entrance: false,
      path: AppRoutes.accountDeleted.path,
      name: AppRoutes.accountDeleted.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const AccountDeletedScreen();
      },
    ),
    ScreenBuilder<PasswordUpdatedScreen>(
      entrance: false,
      path: AppRoutes.passwordUpdated.path,
      name: AppRoutes.passwordUpdated.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const PasswordUpdatedScreen();
      },
    ),
    ScreenBuilder<AddBookScreen>(
      path: AppRoutes.addBook.path,
      name: AppRoutes.addBook.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const AddBookScreen();
      },
    ),
    ScreenBuilder<UploadingScreen>(
      path: AppRoutes.uploading.path,
      name: AppRoutes.uploading.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return UploadingScreen(openReaderWhenReady: state.extra == true);
      },
    ),
    ScreenBuilder<OrderScreen>(
      path: AppRoutes.order.path,
      name: AppRoutes.order.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const OrderScreen();
      },
    ),

    ScreenBuilder<ReaderScreen>(
      entrance: false,
      path: AppRoutes.reader.path,
      name: AppRoutes.reader.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return ReaderScreen(bookId: state.pathParameters['bookId']!);
      },
    ),

    ScreenBuilder<GuestReaderScreen>(
      entrance: false,
      path: AppRoutes.guestReader.path,
      name: AppRoutes.guestReader.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return GuestReaderScreen(args: state.extra! as GuestReaderArgs);
      },
    ),

    ScreenBuilder<ReaderPagesScreen>(
      smoothEntrance: true,
      path: AppRoutes.readerPages.path,
      name: AppRoutes.readerPages.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        final args = state.extra! as ReaderPagesArgs;
        return ReaderPagesScreen(
          bookTitle: args.bookTitle,
          filePath: args.filePath,
          pageCount: args.pageCount,
          currentPage: args.currentPage,
          bookmarks: args.bookmarks,
        );
      },
    ),

    ScreenBuilder<ReaderSearchScreen>(
      path: AppRoutes.readerSearch.path,
      name: AppRoutes.readerSearch.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        final args = state.extra! as ReaderSearchArgs;
        return ReaderSearchScreen(
          filePath: args.filePath,
          pageCount: args.pageCount,
        );
      },
    ),

    ScreenBuilder<ReaderChatsScreen>(
      smoothEntrance: true,
      path: AppRoutes.readerChats.path,
      name: AppRoutes.readerChats.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return ReaderChatsScreen(args: state.extra! as ReaderChatArgs);
      },
    ),

    ScreenBuilder<ReaderChatScreen>(
      smoothEntrance: true,
      path: AppRoutes.readerChat.path,
      name: AppRoutes.readerChat.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return ReaderChatScreen(args: state.extra! as ReaderChatArgs);
      },
    ),

    ScreenBuilder<ReaderMarksScreen>(
      path: AppRoutes.readerMarks.path,
      name: AppRoutes.readerMarks.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        final args = state.extra! as ReaderMarksArgs;
        return ReaderMarksScreen(
          bookTitle: args.bookTitle,
          marks: args.marks,
          voiceNotes: args.voiceNotes,
        );
      },
    ),

    ScreenBuilder<HelpSupportScreen>(
      smoothEntrance: true,
      path: AppRoutes.helpSupport.path,
      name: AppRoutes.helpSupport.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const HelpSupportScreen();
      },
    ),

    ScreenBuilder<PrivacyPolicyScreen>(
      smoothEntrance: true,
      path: AppRoutes.privacyPolicy.path,
      name: AppRoutes.privacyPolicy.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const PrivacyPolicyScreen();
      },
    ),

    ScreenBuilder<MainShellScreen>(
      entrance: false,
      path: AppRoutes.home.path,
      name: AppRoutes.home.name,
      screenBuilder: (BuildContext context, GoRouterState state) {
        return const MainShellScreen();
      },
    ),
  ],
);
