import 'package:flutter/material.dart';
import '../../data/tilavet_secdesi_data.dart';

class SecdePromptVerseList extends StatelessWidget {
  final List<TilavetSecdeItem> items;
  final Set<int> selectedPages;
  final bool isMultiSelect;
  final bool isDark;
  final ValueChanged<int> onTogglePage;

  const SecdePromptVerseList({
    super.key,
    required this.items,
    required this.selectedPages,
    required this.isMultiSelect,
    required this.isDark,
    required this.onTogglePage,
  });

  @override
  Widget build(BuildContext context) {
    final containerBg =
        isDark ? const Color(0xFF12151A) : const Color(0xFFF3F6F4);
    final containerBorder =
        isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.07);

    return Container(
      constraints: const BoxConstraints(maxHeight: 196),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: containerBorder),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final item = items[index];
          return SecdePromptVerseCard(
            item: item,
            isSelected: selectedPages.contains(item.page),
            isMultiSelect: isMultiSelect,
            isDark: isDark,
            onTap: isMultiSelect ? () => onTogglePage(item.page) : null,
          );
        },
      ),
    );
  }
}

class SecdePromptVerseCard extends StatelessWidget {
  final TilavetSecdeItem item;
  final bool isSelected;
  final bool isMultiSelect;
  final bool isDark;
  final VoidCallback? onTap;

  const SecdePromptVerseCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isMultiSelect,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? const Color(0xFF1C2129) : Colors.white;
    final titleColor =
        isDark ? const Color(0xFFFFD56B) : const Color(0xFF1B5E20);
    final arabicColor = isDark ? Colors.white70 : const Color(0xFF334155);
    final pillBg = isDark
        ? const Color(0xFFD4AF37).withValues(alpha: 0.18)
        : const Color(0xFF0F766E).withValues(alpha: 0.1);

    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              if (isMultiSelect) ...[
                Icon(
                  isSelected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 20,
                  color: isSelected
                      ? const Color(0xFF0F766E)
                      : (isDark ? Colors.white38 : Colors.black38),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.sureName} Sûresi, ${item.ayetId}. Âyet',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: pillBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Sayfa ${item.page}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.arabicSnippet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: arabicColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SecdePromptActionButtons extends StatelessWidget {
  final bool isDark;
  final int selectedCount;
  final Color secondaryText;
  final VoidCallback onEdaEttim;
  final VoidCallback onBorcaEkle;
  final VoidCallback onOkumadim;

  const SecdePromptActionButtons({
    super.key,
    required this.isDark,
    required this.selectedCount,
    required this.secondaryText,
    required this.onEdaEttim,
    required this.onBorcaEkle,
    required this.onOkumadim,
  });

  @override
  Widget build(BuildContext context) {
    final canAddDebt = selectedCount > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          key: const Key('tilavet_prompt_eda_ettim'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F766E),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
          ),
          onPressed: onEdaEttim,
          child: const Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Okudum, Secdeyi Yaptım',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Borç eklenmez',
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          key: const Key('tilavet_prompt_borca_ekle'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD97706),
            foregroundColor: Colors.white,
            disabledBackgroundColor:
                isDark ? Colors.white12 : Colors.black12,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
          ),
          onPressed: canAddDebt ? onBorcaEkle : null,
          child: Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Okudum, Borca Ekle (+$selectedCount)',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Sonra kaza etmek üzere borç listesine ekle',
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('tilavet_prompt_okumadim'),
          style: OutlinedButton.styleFrom(
            foregroundColor: secondaryText,
            side: BorderSide(
              color: isDark ? Colors.white24 : Colors.black.withValues(alpha: 0.14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: onOkumadim,
          child: const Text(
            'Hayır, Secde Âyetini Okumadım (Sayma)',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
