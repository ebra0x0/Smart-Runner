/// Reliable counts taken straight from the database.
class CardsCounts {
  const CardsCounts({required this.inCustody, required this.notInLatestFile});

  final int inCustody;
  final int notInLatestFile;

  @override
  bool operator ==(Object other) =>
      other is CardsCounts &&
      other.inCustody == inCustody &&
      other.notInLatestFile == notInLatestFile;

  @override
  int get hashCode => Object.hash(inCustody, notInLatestFile);
}
