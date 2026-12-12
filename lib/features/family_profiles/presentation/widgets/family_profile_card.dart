import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/family_profile_engine.dart';
import '../../domain/family_profiles_repository.dart';

/// Card showing a family profile, its preset tag, red-line restrictions, and actions.
class FamilyProfileCard extends StatelessWidget {
  final FamilyProfile profile;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onEditSensitivity;
  final VoidCallback onSetActive;
  final VoidCallback onDelete;

  const FamilyProfileCard({
    super.key,
    required this.profile,
    required this.canDelete,
    required this.onEdit,
    required this.onEditSensitivity,
    required this.onSetActive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = context.cardBorderColor;
    final textSecondary = context.textSecondaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: profile.isActive ? AppColors.primaryEmerald : borderColor,
          width: profile.isActive ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: profile.isActive ? AppColors.primaryEmerald : borderColor,
                    child: Icon(
                      Icons.person,
                      color: profile.isActive ? Colors.white : textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _ProfileTitleRow(profile: profile)),
                ],
              ),
              const SizedBox(height: 10),
              _ProfileSubtitleBody(profile: profile),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: AppColors.primaryEmerald, size: 20),
                    tooltip: 'Profili Düzenle',
                    visualDensity: VisualDensity.compact,
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.tune_rounded, color: AppColors.primaryEmerald, size: 20),
                    tooltip: 'Puanlama Hassasiyetleri',
                    visualDensity: VisualDensity.compact,
                    onPressed: onEditSensitivity,
                  ),
                  IconButton(
                    icon: Icon(
                      profile.isActive ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: profile.isActive ? AppColors.primaryEmerald : textSecondary,
                    ),
                    tooltip: profile.isActive ? 'Aktif Profil' : 'Aktif Yap',
                    visualDensity: VisualDensity.compact,
                    onPressed: onSetActive,
                  ),
                  if (canDelete)
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: AppColors.dangerRed.withValues(alpha: 0.7),
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: onDelete,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTitleRow extends StatelessWidget {
  final FamilyProfile profile;

  const _ProfileTitleRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            profile.profileName,
            style: TextStyle(
              color: context.textPrimaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        if (profile.isActive) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryEmerald.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'AKTİF',
              style: TextStyle(
                color: AppColors.primaryEmerald,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ProfileSubtitleBody extends StatelessWidget {
  final FamilyProfile profile;

  const _ProfileSubtitleBody({required this.profile});

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primaryMint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.primaryMint.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.tune_rounded, size: 11, color: AppColors.primaryMint),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  FamilyProfilesRepository.presetDisplayName(profile.sensitivity.presetId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primaryMint,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (profile.restrictions.isEmpty)
          Text(
            'Özel kısıtlama eklenmedi (Düzenlemek için dokunun)',
            style: TextStyle(
              color: textSecondary.withValues(alpha: 0.7),
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: profile.restrictions.map((rKey) {
              final meta = FamilyProfileEngine.restrictionMeta[rKey];
              final icon = FamilyProfileEngine.getRestrictionIcon(rKey);
              final fallback = FamilyProfilesRepository.fallbackRestrictionLabels[rKey];
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryEmerald.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 12, color: AppColors.primaryEmerald),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        meta?.shortTag ?? fallback ?? rKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primaryEmerald,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}
