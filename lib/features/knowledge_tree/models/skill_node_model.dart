class SkillNode {
  final String id;
  final String title;
  final String category;
  final String description;
  final int costKP; // Knowledge Points cost
  final bool isUnlocked;
  final String? mascotIdToUnlock;
  final String buffDescription;

  SkillNode({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.costKP,
    this.isUnlocked = false,
    this.mascotIdToUnlock,
    required this.buffDescription,
  });

  SkillNode copyWith({
    bool? isUnlocked,
  }) {
    return SkillNode(
      id: id,
      title: title,
      category: category,
      description: description,
      costKP: costKP,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      mascotIdToUnlock: mascotIdToUnlock,
      buffDescription: buffDescription,
    );
  }
}
