class LoreEntry {
  final String id;
  final String title;
  final String category;
  final String authorMascot;
  final String fullContent;
  final int pageNumber;
  final bool isUnlocked;

  LoreEntry({
    required this.id,
    required this.title,
    required this.category,
    required this.authorMascot,
    required this.fullContent,
    required this.pageNumber,
    this.isUnlocked = true,
  });
}
