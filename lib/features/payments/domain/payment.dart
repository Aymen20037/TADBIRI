import '../../../core/values/money.dart';

enum PaymentDirection {
  inbound('in'),
  outbound('out');

  const PaymentDirection(this.dbValue);

  final String dbValue;

  static PaymentDirection fromDb(String value) =>
      PaymentDirection.values.firstWhere(
        (direction) => direction.dbValue == value,
        orElse: () => PaymentDirection.inbound,
      );
}

class PaymentMethodOption {
  const PaymentMethodOption({
    required this.id,
    required this.code,
    required this.name,
    required this.isCashDrawer,
  });

  final String id;
  final String code;
  final String name;
  final bool isCashDrawer;
}

/// Paiement : encaissement client (`in`) ou reglement fournisseur (`out`).
///
/// Un paiement est toujours relie a un document (vente ou achat) **et** a un
/// tiers, ce qui permet de reconstruire les soldes sans ambiguite.
class Payment {
  const Payment({
    required this.id,
    required this.number,
    required this.direction,
    required this.methodId,
    required this.amountCentimes,
    required this.occurredAt,
    this.saleId,
    this.purchaseId,
    this.customerId,
    this.supplierId,
    this.reference,
    this.note,
    this.methodName,
  });

  final String id;
  final String number;
  final PaymentDirection direction;
  final String methodId;

  /// Libelle du mode de paiement (jointure), pour l'affichage.
  final String? methodName;
  final int amountCentimes;
  final DateTime occurredAt;
  final String? saleId;
  final String? purchaseId;
  final String? customerId;
  final String? supplierId;
  final String? reference;
  final String? note;

  Money get amount => Money(amountCentimes);
  bool get isInbound => direction == PaymentDirection.inbound;
}
