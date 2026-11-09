/// Jour metier au format `YYYYMMDD` (heure locale).
///
/// Les rapports "par jour" doivent utiliser la date locale du commercant, pas
/// l'horodatage UTC : une vente a 23 h 30 doit compter pour le jour en cours.
/// Les instants, eux, restent stockes en UTC (millisecondes epoch).
int businessDateOf(DateTime moment) {
  final local = moment.toLocal();
  return local.year * 10000 + local.month * 100 + local.day;
}

/// Debut de journee locale, utile pour les filtres de periode.
DateTime startOfLocalDay(DateTime moment) {
  final local = moment.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Numero lisible pour un document : `PREFIX-ANNEE-000123`.
String formatDocumentNumber(String prefix, int year, int sequence) {
  return '$prefix-$year-${sequence.toString().padLeft(6, '0')}';
}
