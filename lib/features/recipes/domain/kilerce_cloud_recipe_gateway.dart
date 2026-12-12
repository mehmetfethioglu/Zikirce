import '../../../core/network/kilerce_entitlement_gateway.dart';
import '../../monetization/domain/kilerce_pro_models.dart';
import 'recipe_models.dart';

/// Paginated preview search result from Kilerce Cloudflare D1 API.
class CloudRecipeSearchPage {
  final int page;
  final int limit;
  final bool hasMore;
  final List<KilerRecipe> items;

  const CloudRecipeSearchPage({
    required this.page,
    required this.limit,
    required this.hasMore,
    required this.items,
  });
}

/// Sealed result returned when hydrating a full cloud recipe detail.
sealed class CloudRecipeDetailResult {
  const CloudRecipeDetailResult();
}

class CloudRecipeDetailSuccess extends CloudRecipeDetailResult {
  final KilerRecipe recipe;
  final KilerceEntitlementSnapshot entitlement;

  const CloudRecipeDetailSuccess({
    required this.recipe,
    required this.entitlement,
  });
}

class CloudRecipeProRequired extends CloudRecipeDetailResult {
  final KilerceEntitlementSnapshot entitlement;
  final String message;

  const CloudRecipeProRequired({
    required this.entitlement,
    required this.message,
  });
}

class CloudRecipeDetailFailure extends CloudRecipeDetailResult {
  final String message;

  const CloudRecipeDetailFailure(this.message);
}

/// DIP gateway interface for Kilerce's 23,933-recipe Cloudflare Edge API.
abstract interface class KilerceCloudRecipeGateway
    implements KilerceEntitlementGateway {
  Future<CloudRecipeSearchPage> searchRecipes({
    String query = '',
    String? kilerceCategory,
    String? regionId,
    bool healthyOnly = false,
    bool veganOnly = false,
    bool glutenFree = false,
    int? maxMinutes,
    int page = 1,
    int limit = 20,
  });

  Future<CloudRecipeSearchPage> matchPantry({
    required List<String> pantryTags,
    List<String> expiringTags = const [],
    String? kilerceCategory,
    int limit = 20,
    int offset = 0,
  });

  Future<CloudRecipeDetailResult> fetchRecipeDetail(String recipeId);

  Future<Map<String, String>> signMediaBatch(List<String> relPaths);
}
