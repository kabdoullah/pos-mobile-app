final _measure = RegExp(
  r'(\d) (?=(?:kg|g|mg|l|cl|ml|m|cm|mm)(?![\wÀ-ÿ]))',
  caseSensitive: false,
);

/// Garde une mesure sur une seule ligne : « Riz 5 kg » ne se coupe jamais entre
/// « 5 » et « kg ». Pour l'affichage seulement.
String keepMeasureTogether(String name) =>
    name.replaceAllMapped(_measure, (match) => '${match[1]}\u00A0');
