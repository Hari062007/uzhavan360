import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../services/database/local_storage_service.dart';

/// Modern icon-backed Profile Avatar supporting Camera/Gallery photo selection,
/// remote Supabase Storage URLs, and offline cached bytes.
class ProfileAvatarWidget extends StatelessWidget {
  final String? avatarUrl;
  final Uint8List? previewBytes;
  final double radius;
  final IconData fallbackIcon;
  final bool editable;
  final ValueChanged<Uint8List>? onImagePicked;

  const ProfileAvatarWidget({
    super.key,
    this.avatarUrl,
    this.previewBytes,
    this.radius = 44,
    this.fallbackIcon = Icons.person_rounded,
    this.editable = false,
    this.onImagePicked,
  });

  Future<void> _showPickerSheet(BuildContext context) async {
    if (!editable || onImagePicked == null) return;
    final picker = ImagePicker();

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.backgroundWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                minTileHeight: 56,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardLightGreen,
                  child: Icon(Icons.photo_library_rounded,
                      color: AppColors.primaryGreen),
                ),
                title: Text(
                  context.tr('choose_from_gallery'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600),
                ),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              const SizedBox(height: 8),
              ListTile(
                minTileHeight: 56,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardLightGreen,
                  child: Icon(Icons.camera_alt_rounded,
                      color: AppColors.primaryGreen),
                ),
                title: Text(
                  context.tr('take_photo'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600),
                ),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;
    try {
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        onImagePicked!(bytes);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final localBytes = previewBytes ??
        (editable ? LocalStorageService.instance.getLocalAvatarBytes() : null);

    ImageProvider? bgImage;
    if (localBytes != null && localBytes.isNotEmpty) {
      bgImage = MemoryImage(localBytes);
    } else if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      bgImage = NetworkImage(avatarUrl!);
    }

    final avatar = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primaryGreen, width: 2),
        color: AppColors.cardLightGreen,
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.cardLightGreen,
        backgroundImage: bgImage,
        child: bgImage == null
            ? Icon(
                fallbackIcon,
                size: radius * 1.05,
                color: AppColors.primaryGreen,
              )
            : null,
      ),
    );

    if (!editable) return avatar;

    return InkWell(
      onTap: () => _showPickerSheet(context),
      borderRadius: BorderRadius.circular(radius + 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.backgroundWhite, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 18,
                color: AppColors.textOnPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
