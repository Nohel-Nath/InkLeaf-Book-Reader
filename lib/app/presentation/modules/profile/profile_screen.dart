import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/profile/view_model/profile_view_model.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/change_image_dialog.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/delete_account_dialog.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/edit_name_dialog.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/profile_card.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/profile_group.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/profile_list_item.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/reading_mode_toggle.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// The Profile tab: the account card, account and reading settings, and the
/// log out / delete account actions. It is the body of a tab, so the page
/// frame and the bottom bar come from the main screen.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ScreenState<ProfileScreen> {
  late final ProfileViewModel vm = factoryViewModel(ProfileViewModel.new);

  @override
  void initState() {
    super.initState();
    vm.loadProfile();
    vm.loadReadingMode();
  }

  Future<void> _onReadingModeSelected(ReadingMode mode) async {
    final error = await vm.selectReadingMode(mode);
    if (!mounted || error == null) return;
    showError(message: error);
  }

  /// Opens the Edit name dialog. It stays open until the user cancels or the
  /// name has been saved, and the profile card updates as soon as it is.
  Future<void> _onEditNameTapped() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditNameDialog(
        initialName: vm.name.value ?? '',
        onSave: vm.saveName,
      ),
    );
  }

  /// Logs out and returns to the Login screen. The stack is cleared, so Back
  /// cannot return to a signed-in screen.
  Future<void> _onLogOutTapped() async {
    if (vm.isLoggingOut.value) return;
    final error = await vm.logOut();
    if (!mounted) return;
    if (error == null) {
      context.goNamed(AppRoutes.login.name);
    } else {
      showError(message: error);
    }
  }

  /// Asks for the password, then deletes the account and shows the "Account
  /// deleted" screen. Nothing is deleted unless the password is right.
  Future<void> _onDeleteAccountTapped() async {
    if (vm.isDeleting.value) return;
    final confirmed = await DeleteAccountDialog.show(
      context,
      onCheckPassword: vm.checkPassword,
    );
    if (!confirmed || !mounted) return;
    final error = await vm.deleteAccount();
    if (!mounted) return;
    if (error == null) {
      context.goNamed(AppRoutes.accountDeleted.name);
    } else {
      showError(message: error);
    }
  }

  /// Opens the Change image dialog. It stays open until the user cancels or
  /// the image has been saved, and the card shows the new image as soon as it
  /// is.
  Future<void> _onChangeImageTapped() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeImageDialog(
        initials: vm.initials,
        currentImage: vm.avatar.value,
        onPick: vm.pickAvatar,
        onSave: vm.saveAvatar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(
          height: dimen_56,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: dimen_18),
              child: Text('Profile', style: screenBarTitle),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              dimen_18,
              dimen_4,
              dimen_18,
              dimen_24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
RiseIn(index: 0, child: MultiStateBuilder(
                    states: [vm.name, vm.avatar],
                    builder: (context, _, __) => ProfileCard(
                      initials: vm.initials,
                      title: vm.title,
                      subtitle: vm.subtitle,
                      avatarImage: vm.avatar.value,
                    ),
                  ),),
RiseIn(index: 1, child: ProfileGroup(
                  label: 'Account',
                  children: [
                    ProfileListItem(
                      icon: StrokeIcons.edit,
                      label: 'Edit name',
                      onTap: _onEditNameTapped,
                    ),
                    ProfileListItem(
                      icon: StrokeIcons.image,
                      label: 'Change image',
                      onTap: _onChangeImageTapped,
                    ),
                  ],
                ),),
RiseIn(index: 2, child: ProfileGroup(
                  label: 'Reading',
                  children: [
                    StateBuilder<ReadingMode>(
                      state: vm.readingMode,
                      builder: (context, mode, _) => ProfileListItem(
                        icon: StrokeIcons.openBook,
                        label: 'Page turning',
                        trailing: ReadingModeToggle(
                          selected: mode,
                          onChanged: _onReadingModeSelected,
                        ),
                      ),
                    ),
                  ],
                ),),
RiseIn(index: 3, child: ProfileGroup(
                  children: [
                    ProfileListItem(
                      icon: StrokeIcons.help,
                      label: 'Help & Support',
                      onTap: () => context.pushNamed(AppRoutes.helpSupport.name),
                    ),
                    ProfileListItem(
                      icon: StrokeIcons.shield,
                      label: 'Privacy Policy',
                      onTap: () => context.pushNamed(AppRoutes.privacyPolicy.name),
                    ),
                  ],
                ),),
RiseIn(index: 4, child: ProfileGroup(
                  children: [
                    StateBuilder<bool>(
                      state: vm.isLoggingOut,
                      builder: (context, isLoggingOut, _) => ProfileListItem(
                        icon: StrokeIcons.logout,
                        label: 'Log out',
                        showChevron: false,
                        onTap: isLoggingOut ? null : _onLogOutTapped,
                        trailing: isLoggingOut
                            ? const SizedBox(
                                width: dimen_20,
                                height: dimen_20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: brandPrimary,
                                ),
                              )
                            : null,
                      ),
                    ),
                    StateBuilder<bool>(
                      state: vm.isDeleting,
                      builder: (context, isDeleting, _) => ProfileListItem(
                        icon: StrokeIcons.trash,
                        label: 'Delete account',
                        showChevron: false,
                        isDanger: true,
                        onTap: isDeleting ? null : _onDeleteAccountTapped,
                        trailing: isDeleting
                            ? const SizedBox(
                                width: dimen_20,
                                height: dimen_20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: dangerColor,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),),
],
            ),
          ),
        ),
      ],
    );
  }
}
