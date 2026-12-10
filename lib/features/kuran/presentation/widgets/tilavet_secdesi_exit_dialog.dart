import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../data/tilavet_secdesi_data.dart';
import 'tilavet_secdesi_exit_dialog_parts.dart';

enum TilavetExitChoice {
  edaEttim,
  borcaEkle,
  okumadanGectim,
}

class TilavetSecdesiPromptResult {
  final TilavetExitChoice choice;
  final List<TilavetSecdeItem> selectedSecdes;

  const TilavetSecdesiPromptResult({
    required this.choice,
    required this.selectedSecdes,
  });

  int get debtCountToAdd =>
      choice == TilavetExitChoice.borcaEkle ? selectedSecdes.length : 0;
}

class TilavetSecdesiExitDialog extends StatefulWidget {
  final List<TilavetSecdeItem> encounteredSecdes;
  final bool isPreviousSessionRecovery;

  const TilavetSecdesiExitDialog({
    super.key,
    required this.encounteredSecdes,
    this.isPreviousSessionRecovery = false,
  });

  static Future<TilavetSecdesiPromptResult?> showPrompt(
    BuildContext context, {
    required List<TilavetSecdeItem> encounteredSecdes,
    bool isPreviousSessionRecovery = false,
  }) {
    return showDialog<TilavetSecdesiPromptResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TilavetSecdesiExitDialog(
        encounteredSecdes: encounteredSecdes,
        isPreviousSessionRecovery: isPreviousSessionRecovery,
      ),
    );
  }

  static Future<TilavetExitChoice?> show(
    BuildContext context, {
    required List<TilavetSecdeItem> encounteredSecdes,
    bool isPreviousSessionRecovery = false,
  }) async {
    final result = await showPrompt(
      context,
      encounteredSecdes: encounteredSecdes,
      isPreviousSessionRecovery: isPreviousSessionRecovery,
    );
    return result?.choice;
  }

  @override
  State<TilavetSecdesiExitDialog> createState() =>
      _TilavetSecdesiExitDialogState();
}

class _TilavetSecdesiExitDialogState extends State<TilavetSecdesiExitDialog> {
  late final Set<int> _selectedPages;

  @override
  void initState() {
    super.initState();
    _selectedPages = widget.encounteredSecdes.map((e) => e.page).toSet();
  }

  void _togglePage(int page) {
    HapticService.selectionClick();
    setState(() {
      if (_selectedPages.contains(page)) {
        _selectedPages.remove(page);
      } else {
        _selectedPages.add(page);
      }
    });
  }

  void _submit(TilavetExitChoice choice) {
    final selected = widget.encounteredSecdes
        .where((item) => _selectedPages.contains(item.page))
        .toList(growable: false);
    Navigator.of(context).pop(
      TilavetSecdesiPromptResult(
        choice: choice,
        selectedSecdes: selected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A1E24) : const Color(0xFFFFFDF8);
    final borderColor =
        isDark ? const Color(0xFF3A3224) : const Color(0xFFE5DCC8);
    final primaryText =
        isDark ? const Color(0xFFF3EFE6) : const Color(0xFF1C2925);
    final secondaryText =
        isDark ? const Color(0xFFA7B0BA) : const Color(0xFF526660);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: borderColor, width: 1.3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.16),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SecdePromptHeader(
                  isDark: isDark,
                  isPreviousSessionRecovery: widget.isPreviousSessionRecovery,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                ),
                const SizedBox(height: 14),
                SecdePromptVerseList(
                  items: widget.encounteredSecdes,
                  selectedPages: _selectedPages,
                  isMultiSelect: widget.encounteredSecdes.length > 1,
                  isDark: isDark,
                  onTogglePage: _togglePage,
                ),
                const SizedBox(height: 16),
                SecdePromptActionButtons(
                  isDark: isDark,
                  selectedCount: _selectedPages.length,
                  secondaryText: secondaryText,
                  onEdaEttim: () {
                    HapticService.targetReached();
                    _submit(TilavetExitChoice.edaEttim);
                  },
                  onBorcaEkle: () {
                    HapticService.tapClick();
                    _submit(TilavetExitChoice.borcaEkle);
                  },
                  onOkumadim: () {
                    HapticService.selectionClick();
                    _submit(TilavetExitChoice.okumadanGectim);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SecdePromptHeader extends StatelessWidget {
  final bool isDark;
  final bool isPreviousSessionRecovery;
  final Color primaryText;
  final Color secondaryText;

  const SecdePromptHeader({
    super.key,
    required this.isDark,
    required this.isPreviousSessionRecovery,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = isPreviousSessionRecovery
        ? const Color(0xFFD97706)
        : const Color(0xFF0F766E);
    final badgeLabel = isPreviousSessionRecovery
        ? 'Önceki Oturum Hatırlatması'
        : 'Okuma Oturumu Tamamlandı';
    final title = isPreviousSessionRecovery
        ? 'Son Oturumda Secde Âyeti Vardı'
        : 'Secde Âyetini Okudunuz mu?';
    final description = isPreviousSessionRecovery
        ? 'Önceki okuma oturumunuz tamamlanmadan kapandı. Aşağıdaki secde âyet(ler)ini okuyup tilâvet secdesini yaptınız mı?'
        : 'Bu okuma oturumunda aşağıdaki tilâvet secdesi âyet(ler)i yer alıyordu. Okuyup secde yaptınız mı?';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeColor.withValues(alpha: isDark ? 0.22 : 0.13),
                border: Border.all(color: badgeColor.withValues(alpha: 0.45)),
              ),
              child: const Center(
                child: Text('🕌', style: TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? const Color(0xFFFFD56B) : badgeColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: primaryText,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          description,
          style: TextStyle(
            fontSize: 13,
            color: secondaryText,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
