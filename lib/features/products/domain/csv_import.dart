import 'package:csv/csv.dart';

import '../../../core/values/money.dart';
import '../../../core/values/quantity.dart';
import 'product.dart';
import 'product_service.dart';

/// Ligne de fichier CSV analysee.
class ImportRow {
  const ImportRow({
    required this.lineNumber,
    required this.name,
    required this.unitCode,
    required this.priceRetailCentimes,
    this.priceWholesaleCentimes,
    this.barcode,
    this.stock,
    this.minStockMilli = 0,
    this.error,
  });

  final int lineNumber;
  final String name;
  final String unitCode;
  final int priceRetailCentimes;
  final int? priceWholesaleCentimes;
  final String? barcode;
  final Quantity? stock;
  final int minStockMilli;
  final String? error;

  bool get isValid => error == null;
}

/// Resultat de l'analyse d'un fichier : lignes valides et rejets expliques.
class ParsedImport {
  const ParsedImport({required this.rows});

  final List<ImportRow> rows;

  List<ImportRow> get validRows =>
      rows.where((row) => row.isValid).toList(growable: false);

  List<ImportRow> get invalidRows =>
      rows.where((row) => !row.isValid).toList(growable: false);
}

/// Resultat d'un import applique.
class ImportOutcome {
  const ImportOutcome({required this.imported, required this.skipped});

  final int imported;

  /// Lignes rejetees, y compris celles refusees par le service (code-barres
  /// deja utilise, unite inconnue...). Jamais silencieux : l'ecran les compte.
  final int skipped;
}

/// Import CSV de produits.
///
/// Ordre documente des colonnes (sans ligne d'en-tetes) :
/// `nom, unite, prix_detail, prix_gros, code_barres, stock, seuil`.
///
/// Avec une ligne d'en-tetes, les colonnes sont reconnues **par leur nom** :
/// un fichier a 4, 5 ou 7 colonnes fonctionne, et l'ordre peut changer. C'est
/// indispensable en pratique : un tableur exporte rarement les sept colonnes.
///
/// Choix assume : le CSV est prefere a XLSX pour l'**import**, car il est lisible
/// par tous les tableurs et ne demande aucun analyseur binaire fragile
/// (ADR-12).
class CsvImportService {
  CsvImportService({this.defaultUnitCode = 'piece'});

  final String defaultUnitCode;

  ParsedImport parse(String content) {
    final cleaned = content.startsWith('\uFEFF')
        ? content.substring(1)
        : content;
    // On normalise les fins de ligne : un fichier exporte sous Windows (CRLF)
    // et un fichier Unix (LF) doivent produire exactement le meme resultat.
    final normalized = cleaned.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    // csv 8.x : Csv().decode renvoie une liste de lignes (List<List<dynamic>>).
    // `autoDetect` gere les exports Excel francais (`;` + virgule decimale).
    final rows = Csv(lineDelimiter: '\n', autoDetect: true).decode(normalized);

    if (rows.isEmpty) {
      return const ParsedImport(rows: []);
    }

    final parsed = <ImportRow>[];
    var startIndex = 0;
    var columns = ColumnMap.positional;
    if (_looksLikeHeader(rows.first)) {
      columns = ColumnMap.fromHeader(rows.first);
      startIndex = 1;
    }

    for (var i = startIndex; i < rows.length; i++) {
      final row = rows[i];
      if (row.every((cell) => cell.toString().trim().isEmpty)) {
        continue;
      }
      parsed.add(_parseRow(row, i + 1, columns));
    }
    return ParsedImport(rows: parsed);
  }

  ImportRow _parseRow(List<dynamic> row, int lineNumber, ColumnMap columns) {
    String cell(int index) =>
        index >= 0 && index < row.length ? row[index].toString().trim() : '';

    final name = cell(columns.name);
    final unitRaw = cell(columns.unit);
    final unitCode = unitRaw.isEmpty ? defaultUnitCode : unitRaw.toLowerCase();
    final priceText = cell(columns.price).replaceAll(' ', '');
    final wholesaleText = cell(columns.wholesale).replaceAll(' ', '');
    final barcode = cell(columns.barcode).isEmpty
        ? null
        : cell(columns.barcode);
    final stockText = cell(columns.stock).replaceAll(' ', '');
    final minStockText = cell(columns.minStock).replaceAll(' ', '');

    if (name.isEmpty) {
      return ImportRow(
        lineNumber: lineNumber,
        name: '',
        unitCode: unitCode,
        priceRetailCentimes: 0,
        error: 'nom manquant',
      );
    }

    int price;
    try {
      price = priceText.isEmpty ? 0 : Money.parse(priceText).centimes;
    } on FormatException {
      return ImportRow(
        lineNumber: lineNumber,
        name: name,
        unitCode: unitCode,
        priceRetailCentimes: 0,
        error: 'prix invalide',
      );
    }

    int? wholesale;
    if (wholesaleText.isNotEmpty) {
      try {
        wholesale = Money.parse(wholesaleText).centimes;
      } on FormatException {
        wholesale = null;
      }
    }

    Quantity? stock;
    if (stockText.isNotEmpty) {
      try {
        stock = Quantity.parse(stockText);
      } on FormatException {
        return ImportRow(
          lineNumber: lineNumber,
          name: name,
          unitCode: unitCode,
          priceRetailCentimes: price,
          error: 'quantite invalide',
        );
      }
    }

    int minStock = 0;
    if (minStockText.isNotEmpty) {
      try {
        minStock = Quantity.parse(minStockText).milli;
      } on FormatException {
        minStock = 0;
      }
    }

    return ImportRow(
      lineNumber: lineNumber,
      name: name,
      unitCode: unitCode,
      priceRetailCentimes: price,
      priceWholesaleCentimes: wholesale,
      barcode: barcode,
      stock: stock,
      minStockMilli: minStock,
    );
  }

  bool _looksLikeHeader(List<dynamic> row) {
    if (row.isEmpty) {
      return false;
    }
    // En-tete si au moins deux cellules sont des noms de colonnes connus :
    // evite de confondre un produit nomme "Nom" avec une ligne d'en-tetes.
    final recognized = row
        .map((cell) => ColumnMap.normalize(cell.toString()))
        .where(ColumnMap.knownTokens.contains)
        .length;
    return recognized >= 2;
  }

  /// Applique l'import. Une ligne refusee n'interrompt pas les suivantes, mais
  /// elle est comptee : l'utilisateur voit exactement ce qui a ete importe.
  Future<ImportOutcome> apply({
    required ParsedImport parsed,
    required ProductService products,
    required List<Unit> units,
  }) async {
    final unitByCode = <String, String>{
      for (final unit in units) unit.code.toLowerCase(): unit.id,
    };
    final unitBySymbol = <String, String>{
      for (final unit in units) unit.symbol.toLowerCase(): unit.id,
    };
    final fallbackUnit = unitByCode[defaultUnitCode] ?? units.first.id;

    var imported = 0;
    var skipped = parsed.invalidRows.length;

    for (final row in parsed.validRows) {
      final unitId =
          unitByCode[row.unitCode] ??
          unitBySymbol[row.unitCode] ??
          fallbackUnit;
      try {
        await products.create(
          name: row.name,
          unitId: unitId,
          priceRetailCentimes: row.priceRetailCentimes,
          priceWholesaleCentimes: row.priceWholesaleCentimes,
          barcode: row.barcode,
          minStockMilli: row.minStockMilli,
          openingStock: row.stock,
        );
        imported++;
      } on Object {
        skipped++;
      }
    }

    return ImportOutcome(imported: imported, skipped: skipped);
  }
}

/// Correspondance entre les colonnes du fichier et les champs du produit.
///
/// Sans en-tete, l'ordre documente est utilise. Avec en-tete, chaque colonne est
/// reconnue par son nom : un fichier a 4, 5 ou 7 colonnes fonctionne, et l'ordre
/// peut changer sans casser l'import.
class ColumnMap {
  const ColumnMap({
    required this.name,
    required this.unit,
    required this.price,
    required this.wholesale,
    required this.barcode,
    required this.stock,
    required this.minStock,
  });

  /// Ordre documente : nom, unite, prix_detail, prix_gros, code_barres, stock, seuil.
  static const ColumnMap positional = ColumnMap(
    name: 0,
    unit: 1,
    price: 2,
    wholesale: 3,
    barcode: 4,
    stock: 5,
    minStock: 6,
  );

  final int name;
  final int unit;
  final int price;
  final int wholesale;
  final int barcode;
  final int stock;
  final int minStock;

  static const Map<String, List<String>> _synonyms = {
    'name': ['nom', 'name', 'produit', 'product', 'designation', 'libelle'],
    'unit': ['unite', 'unit', 'um', 'unitede'],
    'price': ['prixdetail', 'prix', 'price', 'prixvente', 'detail'],
    'wholesale': ['prixgros', 'gros', 'wholesale', 'prixdegros'],
    'barcode': ['codebarres', 'codebarre', 'barcode', 'ean', 'code'],
    'stock': ['stock', 'quantite', 'qte', 'qty', 'quantiteinitiale'],
    'minStock': ['seuil', 'seuilalerte', 'minstock', 'min', 'stockmini'],
  };

  static final Set<String> knownTokens = {
    for (final tokens in _synonyms.values) ...tokens,
  };

  /// Minuscules, sans accents ni separateurs : "Code-barres" -> "codebarres".
  static String normalize(String value) {
    var text = value.trim().toLowerCase();
    const accents = {
      '\u00e0': 'a',
      '\u00e2': 'a',
      '\u00e4': 'a',
      '\u00e9': 'e',
      '\u00e8': 'e',
      '\u00ea': 'e',
      '\u00eb': 'e',
      '\u00ee': 'i',
      '\u00ef': 'i',
      '\u00f4': 'o',
      '\u00f6': 'o',
      '\u00f9': 'u',
      '\u00fb': 'u',
      '\u00fc': 'u',
      '\u00e7': 'c',
    };
    accents.forEach((from, to) => text = text.replaceAll(from, to));
    return text.replaceAll(RegExp(r'[\s_\-]'), '');
  }

  static int? _indexOf(List<dynamic> header, String key) {
    final tokens = _synonyms[key]!;
    for (var i = 0; i < header.length; i++) {
      if (tokens.contains(normalize(header[i].toString()))) {
        return i;
      }
    }
    return null;
  }

  factory ColumnMap.fromHeader(List<dynamic> header) {
    return ColumnMap(
      name: _indexOf(header, 'name') ?? positional.name,
      unit: _indexOf(header, 'unit') ?? positional.unit,
      price: _indexOf(header, 'price') ?? positional.price,
      wholesale: _indexOf(header, 'wholesale') ?? -1,
      barcode: _indexOf(header, 'barcode') ?? -1,
      stock: _indexOf(header, 'stock') ?? -1,
      minStock: _indexOf(header, 'minStock') ?? -1,
    );
  }
}
