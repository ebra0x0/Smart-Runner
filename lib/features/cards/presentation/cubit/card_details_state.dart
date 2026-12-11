import 'package:smart_runner/features/cards/domain/entities/card_details.dart';

enum CardDetailsStatus { loading, loaded, notFound, failure }

class CardDetailsState {
  const CardDetailsState({
    this.status = CardDetailsStatus.loading,
    this.details,
  });

  final CardDetailsStatus status;
  final CardDetails? details;

  @override
  bool operator ==(Object other) =>
      other is CardDetailsState &&
      other.status == status &&
      identical(other.details, details);

  @override
  int get hashCode => Object.hash(status, identityHashCode(details));
}
