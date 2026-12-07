import 'package:flutter/material.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/release/hasibu_release_notes.dart';
import '../../domain/pdks_models.dart';
import '../widgets/employee_profile_avatar.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';
import '../widgets/hasibu_user_guide_widgets.dart';
import 'hasibu_release_notes_dialog.dart';
import 'hasibu_shell_destinations.dart';

/// Hasibu sol gezinti kenar çubuğu (masaüstü kalıcı panel & mobil çekmece).
class HasibuShellSidebar extends StatelessWidget {
  final CompanySettings companySettings;
  final List<HasibuShellDestination> destinations;
  final String selectedDestId;
  final bool showHeader;
  final ValueChanged<HasibuShellDestination> onSelect;
  final VoidCallback? onOpenReleaseNotes;

  const HasibuShellSidebar({
    super.key,
    required this.companySettings,
    required this.destinations,
    required this.selectedDestId,
    required this.showHeader,
    required this.onSelect,
    this.onOpenReleaseNotes,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final grouped = <String, List<HasibuShellDestination>>{};
    for (final d in destinations) {
      grouped.putIfAbsent(d.sectionTitle, () => []).add(d);
    }

    return Container(
      color: pal.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader) ...[
            _SidebarBrandHeader(companySettings: companySettings),
            Divider(height: 1, color: pal.border),
          ],
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
              children: [
                for (final entry in grouped.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: pal.textMuted,
                      ),
                    ),
                  ),
                  for (final dest in entry.value)
                    _SidebarNavTile(
                      dest: dest,
                      isSelected: dest.id == selectedDestId,
                      onTap: () => onSelect(dest),
                    ),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
          if (onOpenReleaseNotes != null) ...[
            Divider(height: 1, color: pal.border),
            _SidebarReleaseNotesFooter(onTap: onOpenReleaseNotes!),
          ],
        ],
      ),
    );
  }
}

class _SidebarBrandHeader extends StatelessWidget {
  final CompanySettings companySettings;

  const _SidebarBrandHeader({required this.companySettings});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          CompanyLogoBadge(
            settings: companySettings,
            size: 34,
            borderRadius: 9,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  companySettings.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                Text(
                  'Personel & PDKS',
                  style: TextStyle(fontSize: 11, color: pal.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarReleaseNotesFooter extends StatelessWidget {
  final VoidCallback onTap;

  const _SidebarReleaseNotesFooter({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('sidebar_release_notes_button'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              const Icon(
                Icons.new_releases_outlined,
                size: 18,
                color: Color(0xFF0284C7),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sürüm Notları',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'v$hasibuAppVersion',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  final HasibuShellDestination dest;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.dest,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    const activeColor = Color(0xFF0284C7);
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: isSelected
            ? activeColor.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: ValueKey('nav_${dest.id}'),
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: isSelected
                  ? Border.all(color: activeColor.withValues(alpha: 0.38))
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? dest.selectedIcon : dest.icon,
                  size: 18,
                  color: isSelected ? activeColor : pal.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    dest.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? pal.textPrimary : pal.textSecondary,
                    ),
                  ),
                ),
                if (dest.badgeCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD97706),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${dest.badgeCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sistem ayarları yetkisi olmayan kullanıcılar için kişisel tema & bilgi sayfası.
class HasibuPersonalSettingsPage extends StatelessWidget {
  const HasibuPersonalSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return HasibuFullPageScaffold(
      maxWidth: 720,
      guideTopicId: HasibuGuideTopicId.companyBranches,
      title: const Text(
        'Ayarlar',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: pal.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: pal.border),
            ),
            child: const UserThemeSelectorBar(),
          ),
          const SizedBox(height: 12),
          const HasibuReleaseNotesQuickCard(),
          const SizedBox(height: 12),
          const HasibuUserGuideQuickCard(),
        ],
      ),
    );
  }
}
