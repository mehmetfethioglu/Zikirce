/// Immutable notification title/body pair produced by [KilerceNotificationCopy].
class NotificationMessage {
  final String title;
  final String body;

  const NotificationMessage({
    required this.title,
    required this.body,
  });
}

/// Lightweight summary of a pantry item approaching or past its freshness date.
class ExpiringItemSummary {
  final String name;
  final int daysRemaining;

  const ExpiringItemSummary({
    required this.name,
    required this.daysRemaining,
  });
}

/// Single source of truth for Kilerce's warm, kitchen-companion notification copy.
class KilerceNotificationCopy {
  const KilerceNotificationCopy._();

  static const NotificationMessage testNotification = NotificationMessage(
    title: 'Mutfaktan selam! 👋',
    body:
        'Bildirimlerin hazır; dolaptakiler tazeyken ve menüde eksik varken sana nazikçe haber vereceğiz.',
  );

  /// Formats a natural Turkish list, using `ve` for the final pair or `(+N)` when truncated.
  static String formatTurkishList(List<String> items, {int maxShown = 3}) {
    final List<String> cleaned =
        items.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (cleaned.isEmpty) return '';
    if (cleaned.length == 1) return cleaned.first;
    if (cleaned.length == 2) return '${cleaned[0]} ve ${cleaned[1]}';
    if (cleaned.length <= maxShown) {
      final String head = cleaned.sublist(0, cleaned.length - 1).join(', ');
      return '$head ve ${cleaned.last}';
    }
    final String head = cleaned.take(maxShown).join(', ');
    return '$head (+${cleaned.length - maxShown})';
  }

  /// Builds a context-aware, warm freshness reminder message for [items].
  static NotificationMessage buildExpiryMessage({
    required List<ExpiringItemSummary> items,
    int variantSeed = 0,
  }) {
    if (items.isEmpty) {
      return const NotificationMessage(
        title: 'Dolabına göz atma vakti 🌿',
        body: 'Tazeyken değerlendirebileceğin lezzetli tarifler Kilerce\'de.',
      );
    }

    final List<ExpiringItemSummary> sorted = List<ExpiringItemSummary>.from(items)
      ..sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    final int minDays = sorted.first.daysRemaining;
    final int maxDays = sorted.last.daysRemaining;
    final int seed = variantSeed.abs();
    final String preview = formatTurkishList(
      sorted.map((e) => e.name).toList(),
      maxShown: 3,
    );

    if (maxDays < 0) {
      return _buildExpiredMessage(
        count: sorted.length,
        firstName: sorted.first.name,
        preview: preview,
        seed: seed,
      );
    }

    if (minDays <= 0) {
      return _buildDueTodayMessage(
        sorted: sorted,
        preview: preview,
        seed: seed,
      );
    }

    return _buildApproachingMessage(
      count: sorted.length,
      firstName: sorted.first.name,
      minDays: minDays,
      preview: preview,
      seed: seed,
    );
  }

  static NotificationMessage _buildExpiredMessage({
    required int count,
    required String firstName,
    required String preview,
    required int seed,
  }) {
    if (count == 1) {
      final String body = seed.isEven
          ? 'Tazeliğini bir kontrol etmek ister misin?'
          : 'Bir göz atıp taze kalanları değerlendirelim mi?';
      return NotificationMessage(
        title: 'Dolaptaki $firstName gözünden kaçmış olabilir 👀',
        body: body,
      );
    }
    return NotificationMessage(
      title: 'Dolapta kontrol bekleyen $count ürün var 👀',
      body: '$preview gözünden kaçmış olabilir, tazeliğine bir bakalım.',
    );
  }

  static NotificationMessage _buildDueTodayMessage({
    required List<ExpiringItemSummary> sorted,
    required String preview,
    required int seed,
  }) {
    final List<ExpiringItemSummary> todayItems =
        sorted.where((e) => e.daysRemaining == 0).toList();
    final int count = sorted.length;

    if (count == 1) {
      final String firstName = sorted.first.name;
      final String body = seed.isEven
          ? 'Ziyan olmadan bugünkü sofrada değerlendirecek nefis tarifler hazır.'
          : 'Tazeliği yerindeyken bugün harika bir tarifle değerlendirelim mi?';
      return NotificationMessage(
        title: '$firstName bugün son gününde 🌿',
        body: body,
      );
    }

    if (todayItems.length == 1) {
      return NotificationMessage(
        title:
            '${todayItems.first.name} bugün son gününde (+${count - 1} ürün) 🌿',
        body: '$preview tazeliğini kaybetmeden tariflere göz atalım mı?',
      );
    }

    return NotificationMessage(
      title: 'Bugün değerlendirilecek $count ürün var 🌿',
      body: '$preview tazeliğini kaybetmeden tariflere göz atalım mı?',
    );
  }

  static NotificationMessage _buildApproachingMessage({
    required int count,
    required String firstName,
    required int minDays,
    required String preview,
    required int seed,
  }) {
    final int variant = seed % 3;
    if (count == 1) {
      final String dayPhrase =
          minDays == 1 ? 'Yarın son günü' : 'Tazeliği için son $minDays gün';
      return switch (variant) {
        0 => NotificationMessage(
            title: '$firstName seni bekliyor 🥬',
            body:
                '$dayPhrase; tazeyken değerlendirecek pratik tarifler Kilerce\'de.',
          ),
        1 => NotificationMessage(
            title: '$firstName için güzel bir tarif vakti 🍳',
            body: '$dayPhrase; israf olmadan lezzetli bir öğüne dönüştürelim.',
          ),
        _ => NotificationMessage(
            title: 'Dolaptaki $firstName tazeyken değerlendirelim 🌿',
            body:
                '$dayPhrase; elindekilerle hazırlayabileceğin tarifler hazır.',
          ),
      };
    }

    return switch (variant) {
      0 => NotificationMessage(
          title: 'Dolapta seni bekleyen $count taze lezzet var 🥬',
          body: '$preview tazeliğini kaybetmeden tariflere göz atalım mı?',
        ),
      1 => NotificationMessage(
          title: '$count ürün tazeyken değerlendirilmeyi bekliyor 🌿',
          body: '$preview ile bugün nefis bir sofra kuralım mı?',
        ),
      _ => NotificationMessage(
          title: 'İsraf olmasın: $count ürün seni bekliyor 🍳',
          body: '$preview için pratik değerlendirme tarifleri hazır.',
        ),
    };
  }

  /// Builds a warm morning meal-plan reminder when planned recipes miss pantry items.
  static NotificationMessage buildMorningMenuMessage({
    required List<String> recipeTitles,
    required List<String> missingNames,
    int variantSeed = 0,
  }) {
    final int seed = variantSeed.abs();
    final int missingCount = missingNames.length;
    final String missingPreview = formatTurkishList(missingNames, maxShown: 4);
    final String recipePreview = formatTurkishList(recipeTitles, maxShown: 2);

    if (recipeTitles.length == 1) {
      final String firstRecipe = recipeTitles.first;
      return switch (seed % 3) {
        0 => NotificationMessage(
            title: 'Günaydın! Bugün $firstRecipe var ☀️',
            body:
                'Sadece $missingPreview eksik; alışveriş listene göz atıp yoldan alabilirsin.',
          ),
        1 => NotificationMessage(
            title: 'Bugünkü sofra hazır sayılır: $firstRecipe 🍳',
            body: 'Küçük bir eksik kaldı ($missingPreview). Listene göz atalım mı?',
          ),
        _ => NotificationMessage(
            title: '$firstRecipe için $missingCount küçük eksik var 🛒',
            body: '$missingPreview eksik görünüyor; alışveriş listen seni bekliyor.',
          ),
      };
    }

    return seed.isEven
        ? NotificationMessage(
            title: 'Günaydın! Bugünkü menüde $missingCount küçük eksik var ☀️',
            body:
                '$recipePreview için $missingPreview eksik; alışveriş listene göz atabilirsin.',
          )
        : NotificationMessage(
            title: 'Bugünkü sofran için $missingCount malzeme eksik 🛒',
            body:
                '$recipePreview menüsünde $missingPreview kaldı, yoldan kapabilirsin.',
          );
  }
}
