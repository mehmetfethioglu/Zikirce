import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/recipe_models.dart';
import '../../domain/recipe_taste_profile.dart';
import 'recipe_taste_card_content.dart';
import 'recipe_taste_controls.dart';

/// Interactive Mealbird-style left/right swipe card stack for rating recipes.
class RecipeTasteSwipeDeck extends StatefulWidget {
  final List<EvaluatedRecipeMatch> cards;
  final int likedCount;
  final int dislikedCount;
  final bool canUndo;
  final ValueChanged<EvaluatedRecipeMatch> onSwipeRight;
  final ValueChanged<EvaluatedRecipeMatch> onSwipeLeft;
  final VoidCallback onUndo;
  final ValueChanged<EvaluatedRecipeMatch> onTapCard;
  final VoidCallback? onResetPreferences;
  final VoidCallback? onBackToList;

  const RecipeTasteSwipeDeck({
    super.key,
    required this.cards,
    required this.likedCount,
    required this.dislikedCount,
    required this.canUndo,
    required this.onSwipeRight,
    required this.onSwipeLeft,
    required this.onUndo,
    required this.onTapCard,
    this.onResetPreferences,
    this.onBackToList,
  });

  @override
  State<RecipeTasteSwipeDeck> createState() => _RecipeTasteSwipeDeckState();
}

class _RecipeTasteSwipeDeckState extends State<RecipeTasteSwipeDeck>
    with SingleTickerProviderStateMixin {
  static const double _swipeCommitDistance = 84.0;
  static const double _swipeCommitVelocity = 600.0;

  late final AnimationController _controller;
  Offset _dragOffset = Offset.zero;
  Offset _animStart = Offset.zero;
  Offset _animEnd = Offset.zero;
  EvaluatedRecipeMatch? _flyingCard;
  RecipeTasteVote? _flyingVote;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )
      ..addListener(_onAnimationTick)
      ..addStatusListener(_onAnimationStatus);
  }

  @override
  void dispose() {
    _controller.removeListener(_onAnimationTick);
    _controller.removeStatusListener(_onAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  void _onAnimationTick() {
    if (!mounted) return;
    final double t = Curves.easeOutCubic.transform(_controller.value);
    setState(() {
      _dragOffset = Offset.lerp(_animStart, _animEnd, t) ?? Offset.zero;
    });
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    final EvaluatedRecipeMatch? committedCard = _flyingCard;
    final RecipeTasteVote? committedVote = _flyingVote;
    setState(() {
      _dragOffset = Offset.zero;
      _flyingCard = null;
      _flyingVote = null;
    });
    if (committedCard != null && committedVote != null) {
      if (committedVote == RecipeTasteVote.liked) {
        widget.onSwipeRight(committedCard);
      } else {
        widget.onSwipeLeft(committedCard);
      }
    }
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_controller.isAnimating || widget.cards.isEmpty) return;
    setState(() {
      _dragOffset += Offset(details.delta.dx, details.delta.dy * 0.28);
    });
  }

  void _handleDragEnd(DragEndDetails details, double cardWidth) {
    if (_controller.isAnimating || widget.cards.isEmpty) return;
    final double vx = details.velocity.pixelsPerSecond.dx;
    if (_dragOffset.dx >= _swipeCommitDistance || vx >= _swipeCommitVelocity) {
      _launchFlyOff(RecipeTasteVote.liked, cardWidth);
      return;
    }
    if (_dragOffset.dx <= -_swipeCommitDistance || vx <= -_swipeCommitVelocity) {
      _launchFlyOff(RecipeTasteVote.disliked, cardWidth);
      return;
    }
    _animateBackToCenter();
  }

  void _animateBackToCenter() {
    _flyingCard = null;
    _flyingVote = null;
    _animStart = _dragOffset;
    _animEnd = Offset.zero;
    _controller.forward(from: 0);
  }

  void _launchFlyOff(RecipeTasteVote vote, double cardWidth) {
    if (widget.cards.isEmpty || _controller.isAnimating) return;
    HapticFeedback.lightImpact();
    final double targetX =
        (vote == RecipeTasteVote.liked ? 1.0 : -1.0) * (cardWidth + 140.0);
    _flyingCard = widget.cards.first;
    _flyingVote = vote;
    _animStart = _dragOffset;
    _animEnd = Offset(targetX, _dragOffset.dy + 18);
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final EvaluatedRecipeMatch? topCard =
        widget.cards.isNotEmpty ? widget.cards.first : null;
    final EvaluatedRecipeMatch? nextCard =
        widget.cards.length > 1 ? widget.cards[1] : null;

    return Column(
      children: [
        RecipeTasteDeckHeader(
          likedCount: widget.likedCount,
          dislikedCount: widget.dislikedCount,
          remainingCount: widget.cards.length,
          onBackToList: widget.onBackToList,
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double cardWidth =
                  constraints.maxWidth > 0 ? constraints.maxWidth : 320.0;
              if (topCard == null) {
                return RecipeTasteDeckEmptyState(
                  likedCount: widget.likedCount,
                  dislikedCount: widget.dislikedCount,
                  onResetPreferences: widget.onResetPreferences,
                  onBackToList: widget.onBackToList,
                );
              }
              final double progress =
                  (_dragOffset.dx / _swipeCommitDistance).clamp(-1.0, 1.0);
              final double nextScale = 0.94 + (0.06 * progress.abs());
              final double angle = (_dragOffset.dx / cardWidth) * 0.22;

              return Stack(
                fit: StackFit.expand,
                children: [
                  if (nextCard != null)
                    Transform.scale(
                      scale: nextScale,
                      child: Opacity(
                        opacity: 0.72 + (0.28 * progress.abs()),
                        child: IgnorePointer(
                          child: RecipeTasteCardFace(
                            key: ValueKey('next_${nextCard.recipe.id}'),
                            match: nextCard,
                          ),
                        ),
                      ),
                    ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: _handleDragUpdate,
                    onHorizontalDragEnd: (d) => _handleDragEnd(d, cardWidth),
                    onHorizontalDragCancel: _animateBackToCenter,
                    child: Transform.translate(
                      offset: _dragOffset,
                      child: Transform.rotate(
                        angle: angle,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            RecipeTasteCardFace(
                              key: ValueKey('top_${topCard.recipe.id}'),
                              match: topCard,
                              onTap: () => widget.onTapCard(topCard),
                            ),
                            RecipeTasteSwipeStampOverlay(progress: progress),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final double width =
                constraints.maxWidth > 0 ? constraints.maxWidth : 320.0;
            return RecipeTasteActionBar(
              hasActiveCard: topCard != null,
              canUndo: widget.canUndo && !_controller.isAnimating,
              onDislike: () => _launchFlyOff(RecipeTasteVote.disliked, width),
              onUndo: widget.onUndo,
              onLike: () => _launchFlyOff(RecipeTasteVote.liked, width),
            );
          },
        ),
      ],
    );
  }
}
