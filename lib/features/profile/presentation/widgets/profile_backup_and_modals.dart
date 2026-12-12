import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/services/kilerce_backup_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/user_profile_service.dart';

/// List tile opening Kilerce release notes history.
class ProfileChangelogTile extends StatelessWidget {
  const ProfileChangelogTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.cardBorderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.new_releases_rounded, color: Color(0xFF4CAF50)),
        ),
        title: Text(
          'Sürüm Notları & Yenilikler',
          style: TextStyle(fontWeight: FontWeight.bold, color: context.textPrimaryColor),
        ),
        subtitle: Text(
          'v${ChangelogService.currentVersionName} yeniliklerini ve geçmişi inceleyin',
          style: TextStyle(fontSize: 12, color: context.textSecondaryColor),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => ChangelogService.showHistory(context),
      ),
    );
  }
}

/// Expandable card for offline JSON backup export and restore.
class ProfileOfflineBackupAccordion extends StatelessWidget {
  const ProfileOfflineBackupAccordion({super.key});

  Future<void> _handleOfflineShareBackup() async {
    final backupJson = await KilerceBackupService.exportFullBackupJson();
    await Share.share(
      backupJson,
      subject: 'Kilerce Tam Yedeği (${DateTime.now().toString().substring(0, 10)})',
    );
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;
    final borderColor = context.cardBorderColor;

    return Material(
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: Icon(Icons.folder_zip_outlined, size: 20, color: textSecondary),
          title: Text('Çevrimdışı JSON Yedekleme', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary)),
          subtitle: Text('İnternetsiz ortamlar için manuel metin yedeği', style: TextStyle(fontSize: 11, color: textSecondary)),
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _handleOfflineShareBackup,
                    icon: const Icon(Icons.share_rounded, size: 14),
                    label: const Text('Yedeği Paylaş / İndir', style: TextStyle(fontSize: 11.5)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showProfileOfflineRestoreDialog(context),
                    icon: const Icon(Icons.file_upload_outlined, size: 14),
                    label: const Text('Yedekten Yükle', style: TextStyle(fontSize: 11.5)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showProfileEditNameDialog(BuildContext context, String currentName) async {
  final controller = TextEditingController(text: currentName);
  try {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Kullanıcı Adını Değiştir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Yeni adınız...', border: OutlineInputBorder()),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          ElevatedButton(
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                UserProfileService.instance.updateDisplayName(newName);
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  } finally {
    controller.dispose();
  }
}

void showProfileAvatarPickerModal(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.surfaceColor,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Profil Fotoğrafı Seç', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _PhotoSourceTile(
                icon: Icons.camera_alt_rounded,
                label: 'Kamera',
                onTap: () async {
                  Navigator.pop(ctx);
                  final image = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 400);
                  if (image != null) UserProfileService.instance.updateAvatar(customImagePath: image.path);
                },
              ),
              _PhotoSourceTile(
                icon: Icons.photo_library_rounded,
                label: 'Galeri',
                onTap: () async {
                  Navigator.pop(ctx);
                  final image = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 400);
                  if (image != null) UserProfileService.instance.updateAvatar(customImagePath: image.path);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Veya Hazır Organik Avatar Seç:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          SizedBox(
            height: 70,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: UserProfileService.presetAvatars.length,
              itemBuilder: (_, index) {
                final p = UserProfileService.presetAvatars[index];
                return GestureDetector(
                  onTap: () {
                    UserProfileService.instance.updateAvatar(customImagePath: null, presetAvatarId: p.id);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppColors.primaryEmerald.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: Text(p.emoji, style: const TextStyle(fontSize: 28)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _PhotoSourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PhotoSourceTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primaryMint.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: AppColors.primaryEmerald, size: 28),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

Future<void> showProfileOfflineRestoreDialog(BuildContext context) async {
  final controller = TextEditingController();
  final messenger = ScaffoldMessenger.of(context);
  try {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('JSON Yedeğinden Yükle', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Daha önce kopyaladığınız JSON yedek metnini buraya yapıştırın:', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 4,
              decoration: const InputDecoration(hintText: '{"app": "Kilerce", ...}', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          ElevatedButton(
            onPressed: () async {
              final jsonStr = controller.text.trim();
              if (jsonStr.isEmpty) return;
              final success = await KilerceBackupService.importFullBackupJson(jsonStr);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                messenger.showSnackBar(
                  SnackBar(
                    backgroundColor: success ? AppColors.primaryEmerald : AppColors.dangerRed,
                    content: Text(
                      success
                          ? 'Kiler, tarif ve profil verileriniz başarıyla geri yüklendi!'
                          : 'Hata: Geçersiz yedekleme dosyası formatı.',
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white),
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
  } finally {
    controller.dispose();
  }
}
