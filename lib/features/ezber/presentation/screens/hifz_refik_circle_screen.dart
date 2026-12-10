import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/hifz_refik_models.dart';
import '../../providers/ezber_providers.dart';
import '../../providers/hifz_refik_provider.dart';
import '../widgets/hifz_refik_arz_sheet.dart';
import '../widgets/hifz_refik_cards.dart';
import '../widgets/hifz_refik_sheets.dart';

/// Companion circle & cross-verified recitation (Arz) log screen.
class HifzRefikCircleScreen extends ConsumerWidget {
  const HifzRefikCircleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF121916) : const Color(0xFFF4F8F6);
    final cardBg = isDark ? const Color(0xFF1C2722) : Colors.white;
    final primaryText = isDark ? const Color(0xFFE8F0EC) : const Color(0xFF1E2B27);
    final secondaryText = isDark ? const Color(0xFFA2B5AD) : const Color(0xFF506861);
    final borderStroke = isDark ? const Color(0xFF2C3C35) : const Color(0xFFDCE7E3);

    final stateAsync = ref.watch(hifzRefikControllerProvider);
    final currentHamPage = ref.watch(
      hifzDailyQueueProvider.select((q) => q.valueOrNull?.hamPageId ?? 582),
    );

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Refik & Hoca Halkası',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText),
        ),
        actions: [
          IconButton(
            tooltip: 'QR / Davet Kartım',
            icon: const Icon(Icons.qr_code_2_rounded, color: Color(0xFF0D9488)),
            onPressed: () => HifzRefikQrSheet.show(context),
          ),
        ],
      ),
      body: stateAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Hata: $err')),
        data: (state) {
          final approvedCount =
              state.arzHistory.where((a) => a.status == HifzArzStatus.approved).length;
          final pendingCount =
              state.arzHistory.where((a) => a.status == HifzArzStatus.pending).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              RefikSummaryCard(
                memberCount: state.members.length,
                approvedCount: approvedCount,
                pendingCount: pendingCount,
                cardBg: cardBg,
                onShareQr: () => HifzRefikQrSheet.show(context),
                onAddMember: () => HifzAddRefikSheet.show(context),
              ),
              const SizedBox(height: 18),
              Text(
                'Ders Arkadaşları & Hocalar (${state.members.length})',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: primaryText),
              ),
              const SizedBox(height: 8),
              if (state.members.isEmpty)
                _EmptyInfoCard(
                  cardBg: cardBg,
                  borderStroke: borderStroke,
                  textColor: secondaryText,
                  message:
                      'Henüz eklenmiş Refik veya Hoca yok. "Refik / Hoca Ekle" ile QR kod, davet bağlantısı veya isimle ekleyebilirsiniz.',
                )
              else
                ...state.members.map(
                  (member) => RefikMemberCard(
                    member: member,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                    onSendArz: () => HifzSendArzSheet.show(
                      context,
                      member: member,
                      initialPage: currentHamPage,
                    ),
                    onDelete: () =>
                        ref.read(hifzRefikControllerProvider.notifier).removeMember(member.id),
                  ),
                ),
              const SizedBox(height: 18),
              Text(
                'Dinletme (Arz) Takip Defteri (${state.arzHistory.length})',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: primaryText),
              ),
              const SizedBox(height: 8),
              if (state.arzHistory.isEmpty)
                _EmptyInfoCard(
                  cardBg: cardBg,
                  borderStroke: borderStroke,
                  textColor: secondaryText,
                  message:
                      'Henüz arz kaydı yok. Bir ders arkadaşınıza sayfa dinletip "Ders Dinlet" ile kaydedebilirsiniz.',
                )
              else
                ...state.arzHistory.map(
                  (session) => ArzSessionCard(
                    session: session,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                    onApprove: () => ref.read(hifzRefikControllerProvider.notifier).resolveArzSession(
                          arzId: session.id,
                          status: HifzArzStatus.approved,
                          recordFsrs: true,
                        ),
                    onNeedsReview: () =>
                        ref.read(hifzRefikControllerProvider.notifier).resolveArzSession(
                              arzId: session.id,
                              status: HifzArzStatus.needsReview,
                              recordFsrs: true,
                            ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyInfoCard extends StatelessWidget {
  final Color cardBg;
  final Color borderStroke;
  final Color textColor;
  final String message;

  const _EmptyInfoCard({
    required this.cardBg,
    required this.borderStroke,
    required this.textColor,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderStroke),
      ),
      child: Text(message, style: TextStyle(fontSize: 12.5, color: textColor)),
    );
  }
}
