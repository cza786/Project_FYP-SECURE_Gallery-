class DuplicateGroup {
  final String hash;
  final List<String> photoIds;
  final double similarity;

  DuplicateGroup({
    required this.hash,
    required this.photoIds,
    required this.similarity,
  });

  int get count => photoIds.length;
}
