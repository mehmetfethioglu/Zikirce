import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../domain/organic_score_calculator.dart';
import 'widgets/sensitivity_modal_widgets.dart';

class PersonalSensitivityModal extends StatefulWidget {
  final FamilyProfile profile;
  final VoidCallback? onSaved;

  const PersonalSensitivityModal({
    super.key,
    required this.profile,
    this.onSaved,
  });

  static Future<void> show(
    BuildContext context, {
    required FamilyProfile profile,
    VoidCallback? onSaved,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PersonalSensitivityModal(profile: profile, onSaved: onSaved),
    );
  }

  @override
  State<PersonalSensitivityModal> createState() => _PersonalSensitivityModalState();
}

class _PersonalSensitivityModalState extends State<PersonalSensitivityModal> {
  late PersonalSensitivityConfig _config;
  late Set<String> _restrictions;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _config = widget.profile.sensitivity;
    _restrictions = Set<String>.from(widget.profile.restrictions);
  }

  void _applyPreset(String presetId) {
    setState(() {
      switch (presetId) {
        case 'diabetes':
          _config = PersonalSensitivityConfig.diabetes;
          _restrictions.add('HIGH_SUGAR');
        case 'clean_eating':
          _config = PersonalSensitivityConfig.cleanEating;
          _restrictions.addAll(['SYNTHETIC_COLORS', 'PALM_OIL']);
        case 'heart_health':
          _config = PersonalSensitivityConfig.heartHealth;
          _restrictions.addAll(['HIGH_SODIUM', 'PALM_OIL']);
        case 'child_safe':
          _config = PersonalSensitivityConfig.childSafe;
          _restrictions.addAll(['SYNTHETIC_COLORS', 'HIGH_SUGAR', 'PALM_OIL']);
        case 'custom':
        default:
          _config = _config.copyWith(presetId: 'custom');
      }
    });
  }

  void _toggleRestriction(String key, bool selected) {
    setState(() {
      if (selected) {
        _restrictions.add(key);
        if (key == 'PALM_OIL') _config = _config.copyWith(avoidPalmOil: true);
        if (key == 'HIGH_SUGAR') _config = _config.copyWith(sugarStrictness: 'strict');
        if (key == 'HIGH_SODIUM') _config = _config.copyWith(sodiumStrictness: 'strict');
        if (key == 'SYNTHETIC_COLORS') _config = _config.copyWith(additiveStrictness: 'strict');
      } else {
        _restrictions.remove(key);
        if (key == 'PALM_OIL') _config = _config.copyWith(avoidPalmOil: false);
      }
      _config = _config.copyWith(presetId: 'custom');
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await FamilyProfileEngine.updateProfile(
      profileId: widget.profile.id,
      profileName: widget.profile.profileName,
      restrictions: _restrictions.toList(),
      sensitivity: _config,
    );
    if (!mounted) return;
    widget.onSaved?.call();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.profile.profileName} için sağlık hassasiyetleri ve kısıtlamalar kaydedildi.'),
        backgroundColor: AppColors.primaryEmerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    final textSecondary = context.textSecondaryColor;
    final borderColor = context.borderColor;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(color: textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)),
          ),
          _SensitivityModalHeader(profileName: widget.profile.profileName),
          Divider(height: 1, color: borderColor),
          Expanded(
            child: _SensitivityModalBody(
              config: _config,
              restrictions: _restrictions,
              onApplyPreset: _applyPreset,
              onToggleRestriction: _toggleRestriction,
              onConfigChanged: (next) => setState(() => _config = next),
            ),
          ),
          _SensitivityModalSaveBar(isSaving: _isSaving, onSave: _save),
        ],
      ),
    );
  }
}

class _SensitivityModalHeader extends StatelessWidget {
  final String profileName;

  const _SensitivityModalHeader({required this.profileName});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.primaryEmerald.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.tune_rounded, color: AppColors.primaryEmerald, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Puanlama & Sağlık Hassasiyetleri',
                  style: TextStyle(color: context.textPrimaryColor, fontSize: 17, fontWeight: FontWeight.bold),
                ),
                Text('Profil: $profileName', style: TextStyle(color: context.textSecondaryColor, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, color: context.textSecondaryColor),
          ),
        ],
      ),
    );
  }
}

class _SensitivityModalBody extends StatelessWidget {
  final PersonalSensitivityConfig config;
  final Set<String> restrictions;
  final ValueChanged<String> onApplyPreset;
  final void Function(String key, bool selected) onToggleRestriction;
  final ValueChanged<PersonalSensitivityConfig> onConfigChanged;

  const _SensitivityModalBody({
    required this.config,
    required this.restrictions,
    required this.onApplyPreset,
    required this.onToggleRestriction,
    required this.onConfigChanged,
  });

  String _sugarDesc(String level) {
    if (level == 'strict') return 'Diyabet & Düşük Şeker Modu: 5g üzeri şeker veya glikoz şurubunda ağır ceza.';
    if (level == 'moderate') return 'Orta Hassasiyet: 10g üzeri şeker ve yapay tatlandırıcılarda kesinti.';
    return 'Standart WHO Kriteri: 15g üzeri ilave şekerde kesinti.';
  }

  String _additiveDesc(String level) {
    if (level == 'zero_tolerance') return 'Sıfır Katkı: Tüm sentetik E-kodları ve koruyucularda uyum skoru düşer.';
    if (level == 'strict') return 'Katkı Filtresi: Toksik ve orta riskli tüm katkılar cezalandırılır.';
    return 'Standart: Yalnızca toksik ve yüksek riskli E-kodları cezalandırılır.';
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryMint.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primaryMint.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.psychology_outlined, color: AppColors.primaryMint, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Bu ayarlar ürünlerin ana bilimsel OrganicScore (0-100) puanını bozmaz. Sizin için "% Uyum Skoru"nu kişiselleştirir.',
                  style: TextStyle(color: textPrimary, fontSize: 12, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Hızlı Sağlık Presetleri', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SensitivityPresetCard(label: 'Diyabet / Az Şeker', icon: Icons.bloodtype_outlined, color: Colors.blueAccent, isSelected: config.presetId == 'diabetes', onTap: () => onApplyPreset('diabetes')),
              SensitivityPresetCard(label: 'Temiz & Katkısız', icon: Icons.eco_outlined, color: AppColors.primaryEmerald, isSelected: config.presetId == 'clean_eating', onTap: () => onApplyPreset('clean_eating')),
              SensitivityPresetCard(label: 'Çocuk Güvenli', icon: Icons.child_care_rounded, color: Colors.amber.shade700, isSelected: config.presetId == 'child_safe', onTap: () => onApplyPreset('child_safe')),
              SensitivityPresetCard(label: 'Kalp & Tansiyon', icon: Icons.favorite_outline_rounded, color: Colors.redAccent, isSelected: config.presetId == 'heart_health', onTap: () => onApplyPreset('heart_health')),
              SensitivityPresetCard(label: 'Özel', icon: Icons.tune, color: textSecondary, isSelected: config.presetId == 'custom', onTap: () => onApplyPreset('custom')),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text('Alerji, Diyet & Özel Kısıtlamalar', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: restrictions.isNotEmpty ? AppColors.primaryEmerald.withValues(alpha: 0.15) : context.borderColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${restrictions.length} Aktif Kural',
                style: TextStyle(color: restrictions.isNotEmpty ? AppColors.primaryEmerald : textSecondary, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Bu maddeler ürün içeriğinde tespit edildiğinde anında kırmızı çizgi uyarısı verilir ve uyum skoru düşürülür.',
          style: TextStyle(color: textSecondary, fontSize: 11, height: 1.3),
        ),
        const SizedBox(height: 12),
        ...FamilyProfileEngine.restrictionMeta.entries.map((entry) {
          return SensitivityRestrictionTile(
            title: entry.value.label,
            subtitle: entry.value.description,
            icon: FamilyProfileEngine.getRestrictionIcon(entry.key),
            isSelected: restrictions.contains(entry.key),
            onToggle: (val) => onToggleRestriction(entry.key, val),
          );
        }),
        const SizedBox(height: 20),
        Text('Detaylı Puanlama Toleransları', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        SensitivitySegmentControl(
          title: 'Şeker ve Glikoz Toleransı',
          subtitle: _sugarDesc(config.sugarStrictness),
          icon: Icons.cookie_outlined,
          value: config.sugarStrictness,
          options: const {'normal': 'Standart', 'moderate': 'Orta (<10g)', 'strict': 'Katı (<5g)'},
          onChanged: (val) => onConfigChanged(config.copyWith(sugarStrictness: val, presetId: 'custom')),
        ),
        const SizedBox(height: 14),
        SensitivitySegmentControl(
          title: 'Katkı Maddesi (E-Kodu) Katılığı',
          subtitle: _additiveDesc(config.additiveStrictness),
          icon: Icons.science_outlined,
          value: config.additiveStrictness,
          options: const {'normal': 'Standart', 'strict': 'Katı Filtre', 'zero_tolerance': 'Sıfır Katkı'},
          onChanged: (val) => onConfigChanged(config.copyWith(additiveStrictness: val, presetId: 'custom')),
        ),
        const SizedBox(height: 14),
        SensitivitySegmentControl(
          title: 'Tuz & Sodyum Toleransı',
          subtitle: config.sodiumStrictness == 'strict'
              ? 'Hipertansiyon koruması: 0.3g üzeri sodyum için yüksek ceza.'
              : 'Standart WHO tuz toleransı (0.6g üzeri ceza).',
          icon: Icons.grain_rounded,
          value: config.sodiumStrictness,
          options: const {'normal': 'Standart', 'strict': 'Düşük Sodyum'},
          onChanged: (val) => onConfigChanged(config.copyWith(sodiumStrictness: val, presetId: 'custom')),
        ),
        const SizedBox(height: 16),
        SensitivitySwitchTile(
          title: 'Palmiye (Palm) Yağı İstemiyorum',
          subtitle: 'Formülünde palm yağı bulunan ürünlerin uyum skoru %25 düşürülür.',
          icon: Icons.spa_outlined,
          value: config.avoidPalmOil,
          onChanged: (val) => onConfigChanged(config.copyWith(avoidPalmOil: val, presetId: 'custom')),
        ),
        const SizedBox(height: 12),
        SensitivitySwitchTile(
          title: 'Ultra-İşlenmiş (NOVA 4) Gıdalardan Kaçın',
          subtitle: 'Endüstriyel lezzet artırıcı ve koyulaştırıcı içeren ürünlerde %25 ceza.',
          icon: Icons.factory_outlined,
          value: config.avoidNova4,
          onChanged: (val) => onConfigChanged(config.copyWith(avoidNova4: val, presetId: 'custom')),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _SensitivityModalSaveBar extends StatelessWidget {
  final bool isSaving;
  final VoidCallback onSave;

  const _SensitivityModalSaveBar({required this.isSaving, required this.onSave});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: context.surfaceColor, border: Border(top: BorderSide(color: context.borderColor))),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: isSaving ? null : onSave,
          icon: isSaving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.check_circle_outline, color: Colors.white),
          label: Text(
            isSaving ? 'Kaydediliyor...' : 'Tercihleri Kaydet & Uygula',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
        ),
      ),
    );
  }
}
