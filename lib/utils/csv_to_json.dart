/// Parses an RFC-4180 CSV string into a list of JSON-style maps keyed by
/// the header row.
///
/// Handles quoted fields containing commas, newlines (`\n` or `\r\n`), and
/// escaped double quotes (`""`), as well as an optional UTF-8 BOM.
List<Map<String, dynamic>> csvToJson(String csv) {
  if (csv.isEmpty) return [];

  final input = csv.startsWith('\uFEFF') ? csv.substring(1) : csv;
  final rows = _parseCsvRows(input);
  if (rows.isEmpty) return [];

  final headers = rows.first.map((h) => h.trim()).toList();
  final result = <Map<String, dynamic>>[];

  for (var i = 1; i < rows.length; i++) {
    final row = rows[i];
    // Skip completely empty trailing rows
    if (row.length == 1 && row[0].trim().isEmpty) continue;

    final map = <String, dynamic>{};
    for (var j = 0; j < headers.length; j++) {
      final key = headers[j];
      if (key.isEmpty) continue;
      final value = j < row.length ? row[j] : '';
      map[key] = value.isEmpty ? null : value;
    }
    result.add(map);
  }

  return result;
}

List<List<String>> _parseCsvRows(String input) {
  final rows = <List<String>>[];
  var currentRow = <String>[];
  var currentField = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < input.length; i++) {
    final char = input[i];

    if (inQuotes) {
      if (char == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          currentField.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        currentField.write(char);
      }
    } else {
      if (char == '"') {
        inQuotes = true;
      } else if (char == ',') {
        currentRow.add(currentField.toString());
        currentField = StringBuffer();
      } else if (char == '\r') {
        if (i + 1 < input.length && input[i + 1] == '\n') {
          i++;
        }
        currentRow.add(currentField.toString());
        rows.add(currentRow);
        currentRow = <String>[];
        currentField = StringBuffer();
      } else if (char == '\n') {
        currentRow.add(currentField.toString());
        rows.add(currentRow);
        currentRow = <String>[];
        currentField = StringBuffer();
      } else {
        currentField.write(char);
      }
    }
  }

  if (currentField.isNotEmpty || currentRow.isNotEmpty) {
    currentRow.add(currentField.toString());
    rows.add(currentRow);
  }

  return rows;
}
