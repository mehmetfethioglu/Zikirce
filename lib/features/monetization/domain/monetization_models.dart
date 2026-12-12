/// Domain models for Kilerce volunteer contributions, promo codes, and Pro purchases.
enum VolunteerDetectiveRank {
  novice,
  bronze,
  silver,
  gold,
}

class VolunteerBadgeInfo {
  final VolunteerDetectiveRank rank;
  final String title;
  final String emoji;
  final int totalContributions;

  const VolunteerBadgeInfo({
    required this.rank,
    required this.title,
    required this.emoji,
    required this.totalContributions,
  });
}

enum UserSubscriptionTier { free, pro, lifetimePro, tester }

class ContributionRewardResult {
  final bool success;
  final String message;
  final UserSubscriptionTier tier;
  final int earnedScans;
  final int currentPoints;
  final bool reachedMilestone;
  final String? generatedGiftCode;

  ContributionRewardResult({
    required this.success,
    required this.message,
    required this.tier,
    this.earnedScans = 0,
    this.currentPoints = 0,
    this.reachedMilestone = false,
    this.generatedGiftCode,
  });
}

enum PromoCodeStatus { success, invalid, alreadyRedeemed }

class PromoCodeRedeemResult {
  final PromoCodeStatus status;
  final String message;

  PromoCodeRedeemResult({required this.status, required this.message});
}

class PurchaseResult {
  final bool success;
  final bool userCancelled;
  final String message;

  PurchaseResult({
    required this.success,
    this.userCancelled = false,
    required this.message,
  });
}
