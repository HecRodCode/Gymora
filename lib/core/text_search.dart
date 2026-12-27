const _plain = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
  '-': ' ',
};

/// Lets "extension triceps" find "Extensión de tríceps".
String searchable(String text) => text
    .toLowerCase()
    .replaceAllMapped(RegExp('[áéíóúüñ-]'), (match) => _plain[match[0]]!)
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
