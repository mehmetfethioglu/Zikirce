import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/haptic_service.dart';
import '../../domain/hifz_curriculum_planner.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../providers/ezber_providers.dart';
import 'hifz_curriculum_wizard_parts.dart';

/// Interactive setup wizard for choosing hifz curriculum method, daily pace, and rest days.
class HifzCurriculumWizardSheet extends ConsumerStatefulWidget {
  final HifzCurriculumConfig? initialConfigOverride;
  final Map<int, HifzPageStatus>? statusesOverride;

  const HifzCurriculumWizardSheet({
    super.key,
    this.initialConfigOverride,
    this.statusesOverride,
  });

  static Future<void> show(BuildContext context) {
    HapticService.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HifzCurriculumWizardSheet(),
    );
  }

  @override
  ConsumerState<HifzCurriculumWizardSheet> createState() =>
      _HifzCurriculumWizardSheetState();
}

class _HifzCurriculumWizardSheetState
    extends ConsumerState<HifzCurriculumWizardSheet> {
  late HifzCurriculumConfig _draft;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final liveConfig = ref.read(hifzDailyQueueProvider).valueOrNull?.config;
      _draft = widget.initialConfigOverride ?? liveConfig ?? const HifzCurriculumConfig();
      _initialized = true;
    }
  }

  Future<void> _saveAndClose() async {
    HapticService.roundCompleted();
    final updated = _draft.copyWith(
      isConfigured: true,
      startedAt: _draft.startedAt ?? DateTime.now(),
    );
    await ref.read(ezberNotifierProvider).updateCurriculumConfig(updated);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A2420) : Colors.white;
    final surfaceBg = isDark ? const Color(0xFF23302B) : const Color(0xFFF3F8F5);
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    final accent = isDark ? const Color(0xFF3EA388) : const Color(0xFF2D7D76);
    final borderStroke = isDark ? const Color(0xFF2E3F38) : const Color(0xFFDCE7E3);

    final statuses = widget.statusesOverride ??
        (ref.watch(hifzDailyQueueProvider.select((a) => a.valueOrNull?.statusesByPage)) ??
            const <int, HifzPageStatus>{});
    final projection = HifzCurriculumPlanner.calculateProjection(
      config: _draft,
      statusesByPage: statuses,
    );

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text('🧭 ', style: TextStyle(fontSize: 22, color: accent)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hafızlık Program Sihirbazı', style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.bold, color: primaryText)),
                      Text('Usulünü, günlük temponu ve tekrar günlerini belirle', style: TextStyle(fontSize: 11.5, color: secondaryText)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('1. Hedef & Klasik Usul', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryText)),
                    const SizedBox(height: 8),
                    ...HifzCurriculumMethod.values.map(
                      (m) => HifzMethodOptionTile(
                        method: m,
                        isSelected: _draft.method == m,
                        surfaceBg: surfaceBg,
                        borderStroke: borderStroke,
                        accent: accent,
                        primaryText: primaryText,
                        secondaryText: secondaryText,
                        onTap: () => setState(() => _draft = _draft.copyWith(method: m)),
                      ),
                    ),
                    if (_draft.method == HifzCurriculumMethod.medinaThreeTier)
                      HifzAnchorPagePickerRow(
                        anchorPage: _draft.currentAnchorPage,
                        surfaceBg: surfaceBg,
                        accent: accent,
                        primaryText: primaryText,
                        onChanged: (p) => setState(() => _draft = _draft.copyWith(currentAnchorPage: p)),
                      ),
                    const SizedBox(height: 14),
                    Text('2. Günlük Tempo & Haftalık Ders Günü', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryText)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: HifzCurriculumPlanner.paceOptions.map((pace) {
                        final selected = (_draft.dailyPacePages - pace).abs() < 0.01;
                        return ChoiceChip(
                          label: Text(HifzCurriculumPlanner.paceShortLabel(pace)),
                          selected: selected,
                          selectedColor: accent.withValues(alpha: 0.2),
                          labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: selected ? accent : primaryText),
                          onSelected: (_) => setState(() => _draft = _draft.copyWith(dailyPacePages: pace)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 4),
                    Text(HifzCurriculumPlanner.paceLabel(_draft.dailyPacePages), style: TextStyle(fontSize: 11.5, color: secondaryText)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: HifzCurriculumPlanner.studyDayOptions.map((days) {
                        final selected = _draft.studyDaysPerWeek == days;
                        return ChoiceChip(
                          label: Text('$days Gün / Hafta'),
                          selected: selected,
                          selectedColor: accent.withValues(alpha: 0.2),
                          labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: selected ? accent : primaryText),
                          onSelected: (_) => setState(() => _draft = _draft.copyWith(studyDaysPerWeek: days)),
                        );
                      }).toList(),
                    ),
                    if (_draft.studyDaysPerWeek < 7)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Kalan ${7 - _draft.studyDaysPerWeek} gün yalnızca Pişmiş/Has pekiştirme günüdür.',
                          style: TextStyle(fontSize: 11, color: secondaryText),
                        ),
                      ),
                    const SizedBox(height: 14),
                    HifzProjectionPreviewCard(
                      projection: projection,
                      accent: accent,
                      primaryText: primaryText,
                      secondaryText: secondaryText,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('hifz_wizard_save_btn'),
              onPressed: _saveAndClose,
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Programı Kaydet & Rahleyi Kur', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
