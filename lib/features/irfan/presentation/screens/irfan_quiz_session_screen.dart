import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/irfan_providers.dart';
import '../widgets/irfan_poll_confetti_overlay.dart';
import '../widgets/irfan_quiz_celebration_view.dart';
import '../widgets/irfan_quiz_joker_and_advance.dart';
import '../widgets/irfan_quiz_question_body.dart';
import '../widgets/irfan_quiz_time_up_overlay.dart';
import '../widgets/irfan_quiz_top_header.dart';

/// İrfan Meydanı Oturum Ekranı (Akıllı Kum Saati, Altın/Elmas jokerleri, Elmas Kalkanı, Hikmet Kartı).
class IrfanQuizSessionScreen extends ConsumerStatefulWidget {
  const IrfanQuizSessionScreen({super.key});

  @override
  ConsumerState<IrfanQuizSessionScreen> createState() =>
      _IrfanQuizSessionScreenState();
}

class _IrfanQuizSessionScreenState extends ConsumerState<IrfanQuizSessionScreen>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<int> _confettiTrigger = ValueNotifier<int>(0);
  Timer? _sessionTimer;
  bool _isAppResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sessionTimer = Timer.periodic(
      const Duration(seconds: 1),
      _onTimerTick,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final session = ref.read(irfanQuizNotifierProvider);
      if (session.questions.isEmpty) {
        final started =
            await ref.read(irfanQuizNotifierProvider.notifier).startDailyFive();
        if (!started && mounted) {
          _closeSession();
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppResumed = state == AppLifecycleState.resumed;
  }

  void _onTimerTick(Timer timer) {
    if (!mounted || !_isAppResumed) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    ref.read(irfanQuizNotifierProvider.notifier).tickSecond();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionTimer?.cancel();
    _confettiTrigger.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _closeSession() {
    HapticService.selectionClick();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/irfan');
    }
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToHikmet() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = (_scrollController.position.maxScrollExtent * 0.72)
          .clamp(0.0, _scrollController.position.maxScrollExtent);
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      irfanQuizNotifierProvider.select((s) => s.isAnswered),
      (prev, next) {
        if (prev == false && next == true) {
          final isCorrect =
              ref.read(irfanQuizNotifierProvider).isCurrentCorrect;
          if (isCorrect == true) {
            HapticService.roundCompleted();
            _confettiTrigger.value++;
          } else {
            HapticService.lightImpact();
          }
          _scrollToHikmet();
        } else if (prev == true && next == false) {
          _scrollToTop();
        }
      },
    );

    ref.listen<bool>(
      irfanQuizNotifierProvider.select((s) => s.isShieldUsedOnCurrent),
      (prev, next) {
        if (prev == false && next == true) {
          HapticService.roundCompleted();
          _confettiTrigger.value++;
        }
      },
    );

    final colors = context.colors;
    final isFinished = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.isFinished),
    );
    final isEmpty = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.questions.isEmpty),
    );
    final isTimeUp = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.isTimeUp),
    );

    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isEmpty)
              Center(child: CircularProgressIndicator(color: colors.accent))
            else if (isFinished)
              IrfanQuizCelebrationView(onReturnToHub: _closeSession)
            else
              Column(
                children: [
                  IrfanQuizTopHeader(onClose: _closeSession),
                  Expanded(
                    child: IrfanQuizActiveQuestionBody(
                      scrollController: _scrollController,
                    ),
                  ),
                  const IrfanQuizBottomAdvanceBar(),
                ],
              ),
            if (!isEmpty && !isFinished && isTimeUp)
              const IrfanQuizTimeUpOverlay(),
            IrfanPollConfettiOverlay(trigger: _confettiTrigger),
          ],
        ),
      ),
    );
  }
}
