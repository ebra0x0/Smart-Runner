/// Database counts for cards still in custody and the missing-file subset.
class CardsCounts {
  const CardsCounts({required this.inCustody, required this.notInLatestFile});

  final int inCustody;

  /// Cards in custody that were not present in the latest runner snapshot.
  final int notInLatestFile;

  @override
  bool operator ==(Object other) =>
      other is CardsCounts &&
      other.inCustody == inCustody &&
      other.notInLatestFile == notInLatestFile;

  @override
  int get hashCode => Object.hash(inCustody, notInLatestFile);
}
