import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/group_models.dart';

Future<void> showStudyGroupSheet(BuildContext context) {
  return showModernPopup<void>(
    context: context,
    builder: (_) => const StudyGroupSheet(),
  );
}

class StudyGroupSheet extends ConsumerStatefulWidget {
  const StudyGroupSheet({super.key});

  @override
  ConsumerState<StudyGroupSheet> createState() => _StudyGroupSheetState();
}

class _StudyGroupSheetState extends ConsumerState<StudyGroupSheet> {
  bool _busy = false;

  Future<void> _createGroup() async {
    final name = await _promptInput(
      title: 'Yeni Ders Halkası Kur',
      hint: 'Örn. Gençlik Halkası',
      submitLabel: 'Kur',
    );
    if (name == null || name.trim().length < 2 || !mounted) return;
    setState(() => _busy = true);
    final res = await ref.read(studyGroupServiceProvider).createGroup(name);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.ok) ref.invalidate(myStudyGroupsProvider);
    _snack(res.message);
  }

  Future<void> _joinGroup() async {
    final code = await _promptInput(
      title: 'Halka Koduyla Katıl',
      hint: '6 haneli kod (örn. H7K3M9)',
      submitLabel: 'Katıl',
    );
    if (code == null || code.trim().length < 4 || !mounted) return;
    setState(() => _busy = true);
    final res = await ref.read(studyGroupServiceProvider).joinGroup(code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.ok) ref.invalidate(myStudyGroupsProvider);
    _snack(res.message);
  }

  Future<void> _leaveGroup(StudyGroupSummary group) async {
    setState(() => _busy = true);
    final res =
        await ref.read(studyGroupServiceProvider).leaveGroup(group.groupCode);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.ok) ref.invalidate(myStudyGroupsProvider);
    _snack(res.message);
  }

  Future<String?> _promptInput({
    required String title,
    required String hint,
    required String submitLabel,
  }) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          maxLength: 32,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: Text(submitLabel),
          ),
        ],
      ),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final todayKey = TurkishText.dateKey(DateTime.now());
    final asyncGroups = ref.watch(myStudyGroupsProvider(todayKey));

    return Container(
      constraints: const BoxConstraints(maxHeight: 560),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: palette.inkOutline, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, color: palette.accent, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Özel Ders Halkaları',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Text(
            'Arkadaşlarınla veya okuma grubunla haftalık 27-Soru yarışı yap (en fazla 30 kişi).',
            style: TextStyle(fontSize: 12, color: palette.inkMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _createGroup,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Halka Kur'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _joinGroup,
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: const Text('Kodla Katıl'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: asyncGroups.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => _EmptyGroupsCard(palette: palette),
              data: (groups) {
                if (groups.isEmpty) return _EmptyGroupsCard(palette: palette);
                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _GroupCard(
                    group: groups[i],
                    onShare: () => SharePlus.instance.share(
                      ShareParams(
                        text:
                            'Cühela "${groups[i].name}" ders halkamıza katıl! Halka Kodu: ${groups[i].groupCode}',
                      ),
                    ),
                    onLeave: () => _leaveGroup(groups[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyGroupsCard extends StatelessWidget {
  const _EmptyGroupsCard({required this.palette});
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        'Henüz bir ders halkasına katılmadın. Yeni bir halka kurup kodunu arkadaşlarınla paylaşabilirsin.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: palette.inkMuted),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.onShare,
    required this.onLeave,
  });

  final StudyGroupSummary group;
  final VoidCallback onShare;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Kod: ${group.groupCode} • ${group.memberCount}/${group.maxMembers} kişi',
                      style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Kodu Paylaş',
                onPressed: onShare,
                icon: Icon(Icons.share_rounded, size: 18, color: palette.accent),
              ),
              IconButton(
                tooltip: 'Ayrıl',
                onPressed: onLeave,
                icon: Icon(Icons.logout_rounded, size: 18, color: palette.coral),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final m in group.entries.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '#${m.rank}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: m.isCurrentPlayer ? palette.warm : palette.inkMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      m.nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            m.isCurrentPlayer ? FontWeight.w900 : FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${m.weeklyScore} P',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: palette.accent,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
