import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/kiler_models.dart';
import 'voice_pantry_mic_button.dart';

export 'quick_ingredient_zone_controls.dart';

/// Bottom sheet container shell providing consistent height, radius, and padding.
class QuickSheetContainerShell extends StatelessWidget {
  final Widget child;

  const QuickSheetContainerShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 14,
      ),
      child: child,
    );
  }
}

/// Top drag handle indicator for the quick ingredient bottom sheet.
class QuickSheetDragHandle extends StatelessWidget {
  const QuickSheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 4,
        decoration: BoxDecoration(
          color: context.textSecondaryColor.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

/// Header row displaying the quick ingredient intake title and close action.
class QuickSheetTitleBar extends StatelessWidget {
  final VoidCallback onClose;

  const QuickSheetTitleBar({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primaryEmerald.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.storefront_rounded,
            color: AppColors.primaryEmerald,
            size: 21,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pazar, Kasap & Kiler Girişi',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Barkodsuz taze ürünleri toplu yazın veya dokunup seçin',
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onClose,
          icon: Icon(Icons.close_rounded, color: context.textSecondaryColor),
        ),
      ],
    );
  }
}

/// Natural-language pantry input row with voice dictation and submit button.
class QuickSmartNaturalInputRow extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  const QuickSmartNaturalInputRow({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmit,
  });

  void _applyVoiceTranscript(String transcript) {
    final current = controller.text.trim();
    controller.text = current.isEmpty ? transcript : '$current, $transcript';
    onChanged(controller.text);
    onSubmit();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmit(),
            textInputAction: TextInputAction.done,
            style: TextStyle(color: context.textPrimaryColor, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Örn: yarım kilo kıyma, 2 kg domates, ev salçası...',
              hintStyle: TextStyle(
                color: context.textSecondaryColor,
                fontSize: 12,
              ),
              prefixIcon: const Icon(
                Icons.auto_fix_high_rounded,
                color: AppColors.primaryEmerald,
                size: 19,
              ),
              filled: true,
              fillColor: Theme.of(context).scaffoldBackgroundColor,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.cardBorderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.cardBorderColor),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        VoicePantryMicButton(onTranscriptCaptured: _applyVoiceTranscript),
        const SizedBox(width: 6),
        ElevatedButton(
          onPressed: onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryEmerald,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Ekle',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

/// Live preview line summarizing items parsed from the current text input.
class QuickLiveParseHintLine extends StatelessWidget {
  final List<DraftPantryAddition> previewItems;

  const QuickLiveParseHintLine({super.key, required this.previewItems});

  @override
  Widget build(BuildContext context) {
    final summary = previewItems
        .map((d) => '${d.emoji} ${d.name} (${d.unitLabel})')
        .join(', ');
    return Text(
      '✨ Algılanan (${previewItems.length}): $summary',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: AppColors.primaryEmerald,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

/// Horizontal scrollable strip of unbarcoded market source channel tabs.
class QuickChannelTabStrip extends StatelessWidget {
  final UnbarcodedSourceChannel selectedChannel;
  final ValueChanged<UnbarcodedSourceChannel> onSelect;

  const QuickChannelTabStrip({
    super.key,
    required this.selectedChannel,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: UnbarcodedSourceChannel.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final channel = UnbarcodedSourceChannel.values[index];
          final isSelected = channel == selectedChannel;
          return InkWell(
            onTap: () => onSelect(channel),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryEmerald
                    : Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryEmerald
                      : context.cardBorderColor,
                ),
              ),
              child: Text(
                '${channel.emoji} ${channel.label}',
                style: TextStyle(
                  color: isSelected ? Colors.white : context.textPrimaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Subtitle line describing the currently selected source channel.
class QuickChannelSubtitle extends StatelessWidget {
  final UnbarcodedSourceChannel channel;

  const QuickChannelSubtitle({super.key, required this.channel});

  @override
  Widget build(BuildContext context) {
    return Text(
      '${channel.emoji} ${channel.subtitle}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: context.textSecondaryColor,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

/// Action button to batch-select missing starter home pantry staples.
class QuickStarterHomeButton extends StatelessWidget {
  final VoidCallback onPressed;

  const QuickStarterHomeButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryEmerald,
          side: BorderSide(
            color: AppColors.primaryEmerald.withValues(alpha: 0.55),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
        label: const Text(
          'Evdeki Eksik Temel Malzemeleri Toplu Seç',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
