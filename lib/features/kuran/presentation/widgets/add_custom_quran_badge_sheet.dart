import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/models/badge_models.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/custom_badge_service.dart';
import '../../../gamification/services/golden_day_service.dart';
import 'add_custom_quran_badge_sections.dart';
import 'custom_quran_badge_form_helper.dart';

class AddCustomQuranBadgeSheet extends ConsumerStatefulWidget {
  final VoidCallback? onBadgeCreated;
  final int? initialSurahId;
  final CustomQuranBadge? badgeToEdit;

  const AddCustomQuranBadgeSheet({
    super.key,
    this.onBadgeCreated,
    this.initialSurahId,
    this.badgeToEdit,
  });

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onBadgeCreated,
    int? initialSurahId,
    CustomQuranBadge? badgeToEdit,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddCustomQuranBadgeSheet(
        onBadgeCreated: onBadgeCreated,
        initialSurahId: initialSurahId,
        badgeToEdit: badgeToEdit,
      ),
    );
  }

  @override
  ConsumerState<AddCustomQuranBadgeSheet> createState() =>
      _AddCustomQuranBadgeSheetState();
}

class _AddCustomQuranBadgeSheetState
    extends ConsumerState<AddCustomQuranBadgeSheet> {
  final _titleController = TextEditingController();
  String _selectedScope = 'Sure Okuma';
  int _selectedSurahIndex = 55;
  int _selectedJuzIndex = 28;
  String _selectedPageOption = '5 Sayfa/Gün';
  int _selectedTargetDays = 40;
  int _selectedDailyTarget = 1;
  String _selectedEmoji = '📖';
  final String _selectedColorHex = '#FF5252';

  @override
  void initState() {
    super.initState();
    final editBadge = widget.badgeToEdit;
    if (editBadge != null) {
      _applyBadgeToEdit(editBadge);
    } else if (widget.initialSurahId != null) {
      _selectedScope = 'Sure Okuma';
      final idx = SurahDataProvider.surahs
          .indexWhere((s) => s.id == widget.initialSurahId);
      if (idx >= 0) {
        _selectedSurahIndex = idx;
        _titleController.text =
            '${SurahDataProvider.surahs[idx].name} Sûresi Rozeti';
      }
    }
  }

  void _applyBadgeToEdit(CustomQuranBadge b) {
    _titleController.text = b.title;
    _selectedEmoji = b.iconEmoji;
    _selectedTargetDays = b.targetDays;
    _selectedDailyTarget = b.dailyTarget;
    _selectedScope = b.scope == 'Surah'
        ? 'Sure Okuma'
        : (b.scope == 'Juz'
            ? 'Cüz Okuma'
            : (b.scope == 'Page' ? 'Sayfa Okuma' : 'Hatim Takibi'));
    if (b.scope == 'Surah') {
      final sid = int.tryParse(b.scopeValue);
      if (sid != null) {
        final idx = SurahDataProvider.surahs.indexWhere((s) => s.id == sid);
        if (idx >= 0) _selectedSurahIndex = idx;
      }
    } else if (b.scope == 'Juz') {
      final jid = int.tryParse(b.scopeValue);
      if (jid != null && jid >= 1 && jid <= 30) _selectedJuzIndex = jid - 1;
    } else if (b.scope == 'Page') {
      _selectedPageOption = b.scopeValue;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _saveBadge() async {
    var title = _titleController.text.trim();
    if (title.isEmpty) {
      title = widget.badgeToEdit?.title ?? 'Özel Kur\'an Rozetim';
    }
    final activeSession = ref.read(activeSessionProvider);

    if (widget.badgeToEdit != null) {
      final existing = widget.badgeToEdit!;
      existing.title = title;
      existing.targetDays = _selectedTargetDays;
      existing.dailyTarget = _selectedDailyTarget;
      if (existing.targetDays <= 0) existing.isUnlocked = true;
      await CustomBadgeService.saveCustomBadge(existing, activeSession.id);
      ref.read(badgeRefreshTriggerProvider.notifier).state++;
      widget.onBadgeCreated?.call();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✨ "$title" rozeti güncellendi!'),
            backgroundColor: const Color(0xFF2E7D32),
          ),
        );
      }
      return;
    }

    final resolved = CustomQuranBadgeFormHelper.resolveScopeSelection(
      selectedScope: _selectedScope,
      selectedSurahIndex: _selectedSurahIndex,
      selectedJuzIndex: _selectedJuzIndex,
      selectedPageOption: _selectedPageOption,
    );
    final immediate = widget.initialSurahId != null;
    final newBadge = CustomQuranBadge(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      scope: resolved.scope,
      scopeValue: resolved.scopeValue,
      scopeDisplayName: resolved.scopeDisplayName,
      targetDays: _selectedTargetDays,
      dailyTarget: _selectedDailyTarget,
      todayReadCount: immediate ? 1 : 0,
      todayDate: GoldenDayService.getTodayStr(),
      totalReadCount: immediate ? 1 : 0,
      currentStreak: immediate ? 1 : 0,
      bestStreak: immediate ? 1 : 0,
      lastReadDate: immediate ? GoldenDayService.getTodayStr() : '',
      iconEmoji: _selectedEmoji,
      glowColorHex: _selectedColorHex,
      isUnlocked: _selectedTargetDays <= 0,
    );

    await CustomBadgeService.saveCustomBadge(newBadge, activeSession.id);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    widget.onBadgeCreated?.call();
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✨ "$title" rozeti başarıyla oluşturuldu!'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    }
  }

  Widget _scopeSpecificField() {
    if (_selectedScope == 'Sure Okuma') {
      return CustomBadgeDropdownField<int>(
        label: 'Sure Seçimi',
        value: _selectedSurahIndex,
        items: List.generate(SurahDataProvider.surahs.length, (idx) {
          final s = SurahDataProvider.surahs[idx];
          return DropdownMenuItem(value: idx, child: Text('${s.id}. ${s.name} (${s.ayetSayisi} Ayet)'));
        }),
        onChanged: (v) { if (v != null) setState(() => _selectedSurahIndex = v); },
      );
    }
    if (_selectedScope == 'Cüz Okuma') {
      return CustomBadgeDropdownField<int>(
        label: 'Cüz Seçimi',
        value: _selectedJuzIndex,
        items: List.generate(30, (idx) => DropdownMenuItem(value: idx, child: Text('${idx + 1}. Cüz'))),
        onChanged: (v) { if (v != null) setState(() => _selectedJuzIndex = v); },
      );
    }
    if (_selectedScope == 'Sayfa Okuma') {
      return CustomBadgeDropdownField<String>(
        label: 'Günlük Sayfa Hedefi',
        value: _selectedPageOption,
        items: CustomQuranBadgeFormHelper.pageOptions
            .map((p) => DropdownMenuItem(value: p, child: Text(p)))
            .toList(),
        onChanged: (v) { if (v != null) setState(() => _selectedPageOption = v); },
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final targetDaysItems = CustomQuranBadgeFormHelper.mergePresetOption(
      CustomQuranBadgeFormHelper.targetDaysPresets,
      _selectedTargetDays,
    );
    final dailyTargetItems = CustomQuranBadgeFormHelper.mergePresetOption(
      CustomQuranBadgeFormHelper.dailyTargetPresets,
      _selectedDailyTarget,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AddCustomQuranBadgeHeader(
                isEditMode: widget.badgeToEdit != null,
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 18),
              CustomBadgeTitleField(controller: _titleController),
              const SizedBox(height: 14),
              CustomBadgeDropdownField<String>(
                label: 'Okuma Türü',
                value: _selectedScope,
                items: CustomQuranBadgeFormHelper.scopes
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) { if (v != null) setState(() => _selectedScope = v); },
              ),
              const SizedBox(height: 14),
              _scopeSpecificField(),
              if (_selectedScope != 'Hatim Takibi') const SizedBox(height: 14),
              CustomBadgeDropdownField<int>(
                label: 'Hedef Okuma Sayısı (Toplam Hedef)',
                value: _selectedTargetDays,
                items: targetDaysItems
                    .map((d) => DropdownMenuItem(value: d, child: Text(CustomQuranBadgeFormHelper.targetDayLabel(d))))
                    .toList(),
                onChanged: (val) {
                  if (val == -1) {
                    CustomQuranBadgeFormHelper.showCustomNumberInputDialog(
                      context: context,
                      title: 'Özel Hedef Sayısı',
                      hintText: 'Örn: 50, 77, 500, 1000...',
                      initialValue: _selectedTargetDays > 0 ? _selectedTargetDays : 100,
                      onConfirm: (v) => setState(() => _selectedTargetDays = v),
                    );
                  } else if (val != null) {
                    setState(() => _selectedTargetDays = val);
                  }
                },
              ),
              const SizedBox(height: 14),
              CustomBadgeDropdownField<int>(
                label: 'Günlük Okuma Hedefi (Günde Kaç Adet?)',
                value: _selectedDailyTarget,
                items: dailyTargetItems
                    .map((d) => DropdownMenuItem(value: d, child: Text(CustomQuranBadgeFormHelper.dailyTargetLabel(d))))
                    .toList(),
                onChanged: (val) {
                  if (val == -1) {
                    CustomQuranBadgeFormHelper.showCustomNumberInputDialog(
                      context: context,
                      title: 'Özel Günlük Okuma Hedefi',
                      hintText: 'Örn: 3, 5, 10, 50...',
                      initialValue: _selectedDailyTarget > 0 ? _selectedDailyTarget : 3,
                      onConfirm: (v) => setState(() => _selectedDailyTarget = v),
                    );
                  } else if (val != null) {
                    setState(() => _selectedDailyTarget = val);
                  }
                },
              ),
              const SizedBox(height: 16),
              CustomBadgeEmojiAndSubmit(
                emojis: CustomQuranBadgeFormHelper.emojis,
                selectedEmoji: _selectedEmoji,
                isEditMode: widget.badgeToEdit != null,
                onEmojiSelected: (e) => setState(() => _selectedEmoji = e),
                onSubmit: _saveBadge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
