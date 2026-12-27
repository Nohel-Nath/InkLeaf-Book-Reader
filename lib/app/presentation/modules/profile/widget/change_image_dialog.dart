import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/profile/view_model/profile_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Dialog for changing the profile image: choose Camera or Gallery, crop the
/// photo, see it in the preview, then Save.
///
/// Like the Edit name dialog it cannot be dismissed by tapping outside it or
/// with the back button; it closes only through Cancel, or after the image was
/// saved. Show it with `showDialog(barrierDismissible: false, ...)`.
class ChangeImageDialog extends StatefulWidget {
  final String initials;

  /// The current image, shown in the preview until a new one is chosen.
  final ImageProvider? currentImage;

  /// Picks and crops an image. Asks for the camera permission when needed.
  final Future<AvatarPick> Function(AvatarSource source) onPick;

  /// Uploads the image. Returns null on success, or the message to show.
  final Future<String?> Function(Uint8List bytes) onSave;

  const ChangeImageDialog({
    required this.initials,
    required this.onPick,
    required this.onSave,
    this.currentImage,
    super.key,
  });

  @override
  State<ChangeImageDialog> createState() => _ChangeImageDialogState();
}

class _ChangeImageDialogState extends State<ChangeImageDialog> {
  final MutableState<Uint8List?> _picked =
      MutableState<Uint8List?>(initialValue: null);
  final MutableState<bool> _isPicking = MutableState<bool>(initialValue: false);
  final MutableState<bool> _isSaving = MutableState<bool>(initialValue: false);
  final MutableState<String?> _errorText =
      MutableState<String?>(initialValue: null);

  bool get _isBusy => _isPicking.value || _isSaving.value;

  @override
  void dispose() {
    _picked.dispose();
    _isPicking.dispose();
    _isSaving.dispose();
    _errorText.dispose();
    super.dispose();
  }

  Future<void> _pick(AvatarSource source) async {
    if (_isBusy) return;
    _isPicking.value = true;
    _errorText.value = null;

    final pick = await widget.onPick(source);
    if (!mounted) return;

    _isPicking.value = false;
    if (pick.bytes != null) {
      _picked.value = pick.bytes;
    } else if (pick.errorMessage != null) {
      _errorText.value = pick.errorMessage;
    }
  }

  Future<void> _save() async {
    final bytes = _picked.value;
    if (bytes == null || _isBusy) return;
    _isSaving.value = true;
    _errorText.value = null;

    final error = await widget.onSave(bytes);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    _isSaving.value = false;
    _errorText.value = error;
  }

  @override
  Widget build(BuildContext context) {
    // Back is blocked as well, so the only ways out are Cancel and a
    // successful save.
    return MultiStateBuilder(
      states: [_picked, _isPicking, _isSaving, _errorText],
      builder: (context, _, __) => _buildDialog(),
    );
  }

  Widget _buildDialog() {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: surfaceWhite,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: dimen_18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(dimen_28),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(dimen_24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: dimen_54,
                height: dimen_54,
                margin: const EdgeInsets.only(bottom: dimen_16),
                decoration: BoxDecoration(
                  color: brandSoft,
                  borderRadius: BorderRadius.circular(dimen_18),
                ),
                child: const Center(
                  child: StrokeIcon(
                    StrokeIcons.image,
                    size: dimen_26,
                    color: brandPrimary,
                  ),
                ),
              ),
              const Text('Change image', style: dialogTitle),
              const SizedBox(height: dimen_8),
              const Text(
                'Take a photo or choose one from your gallery, then crop it '
                'to fit.',
                style: dialogBody,
              ),
              const SizedBox(height: dimen_20),
              Center(child: _buildPreview()),
              const SizedBox(height: dimen_20),
              Row(
                children: [
                  Expanded(
                    child: _SourceTile(
                      key: const Key('pick_camera'),
                      icon: StrokeIcons.camera,
                      label: 'Camera',
                      onTap: _isBusy ? null : () => _pick(AvatarSource.camera),
                    ),
                  ),
                  const SizedBox(width: dimen_10),
                  Expanded(
                    child: _SourceTile(
                      key: const Key('pick_gallery'),
                      icon: StrokeIcons.image,
                      label: 'Gallery',
                      onTap: _isBusy ? null : () => _pick(AvatarSource.gallery),
                    ),
                  ),
                ],
              ),
              if (_errorText.value != null) ...[
                const SizedBox(height: dimen_12),
                Text(_errorText.value!, style: fieldError),
              ],
              const SizedBox(height: dimen_20),
              Row(
                children: [
                  Expanded(
                    child: _CancelButton(
                      onPressed:
                          _isBusy ? null : () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: dimen_10),
                  Expanded(
                    // Nothing to save until an image has been chosen.
                    child: AuthButton(
                      label: 'Save',
                      isLoading: _isSaving.value,
                      onPressed: _picked.value == null || _isPicking.value
                          ? null
                          : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A round preview: the newly chosen image, else the current one, else the
  /// user's initials.
  Widget _buildPreview() {
    const size = 104.0;
    final picked = _picked.value;
    final ImageProvider? image =
        picked != null ? MemoryImage(picked) : widget.currentImage;

    final initialsView = Center(
      child:
          Text(widget.initials, style: avatarInitials.copyWith(fontSize: 34)),
    );

    return Container(
      key: const Key('image_preview'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: brandSoft,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image == null)
              initialsView
            else
              Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => initialsView,
              ),
            if (_isPicking.value)
              ColoredBox(
                color: surfaceWhite.withValues(alpha: 0.7),
                child: const Center(
                  child: SizedBox(
                    width: dimen_28,
                    height: dimen_28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: brandPrimary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final StrokeIcons icon;
  final String label;
  final VoidCallback? onTap;

  const _SourceTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Material(
        color: brandSoft,
        borderRadius: BorderRadius.circular(dimen_18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: dimen_14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StrokeIcon(icon, size: 24, color: brandPrimary),
                const SizedBox(height: dimen_6),
                Text(label, style: tileLabel),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const _CancelButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Material(
        color: brandSoft,
        borderRadius: BorderRadius.circular(dimen_18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: const SizedBox(
            height: dimen_54,
            child: Center(child: Text('Cancel', style: softButtonLabel)),
          ),
        ),
      ),
    );
  }
}
