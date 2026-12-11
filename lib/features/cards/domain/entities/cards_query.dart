import 'package:smart_runner/core/database/enums/database_enums.dart';

/// Which custody statuses the list shows. Only statuses that the current
/// import flow can actually produce are offered (see docs/CARDS_FEATURE.md).
enum CustodyFilter {
  /// In custody plus cards absent from the latest file (default).
  active,
  inCustody,
  notInLatestFile,
}

/// Immutable description of what the Cards list should contain.
class CardsQuery {
  const CardsQuery({
    this.searchText = '',
    this.custodyFilter = CustodyFilter.active,
    this.destination,
    this.limit = defaultLimit,
  });

  static const int defaultLimit = 50;

  final String searchText;
  final CustodyFilter custodyFilter;
  final DeliveryDestination? destination;
  final int limit;

  /// True when anything narrows the default list (search or a filter).
  bool get hasActiveCriteria =>
      searchText.isNotEmpty ||
      custodyFilter != CustodyFilter.active ||
      destination != null;

  Set<CustodyStatus> get custodyStatuses => switch (custodyFilter) {
    CustodyFilter.active => {
      CustodyStatus.inCustody,
      CustodyStatus.notInLatestFile,
    },
    CustodyFilter.inCustody => {CustodyStatus.inCustody},
    CustodyFilter.notInLatestFile => {CustodyStatus.notInLatestFile},
  };

  CardsQuery copyWith({
    String? searchText,
    CustodyFilter? custodyFilter,
    DeliveryDestination? destination,
    bool clearDestination = false,
    int? limit,
  }) {
    return CardsQuery(
      searchText: searchText ?? this.searchText,
      custodyFilter: custodyFilter ?? this.custodyFilter,
      destination: clearDestination ? null : (destination ?? this.destination),
      limit: limit ?? this.limit,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardsQuery &&
          other.searchText == searchText &&
          other.custodyFilter == custodyFilter &&
          other.destination == destination &&
          other.limit == limit;

  @override
  int get hashCode =>
      Object.hash(searchText, custodyFilter, destination, limit);
}
