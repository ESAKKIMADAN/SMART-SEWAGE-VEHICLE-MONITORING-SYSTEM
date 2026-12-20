/// Indian vehicle number-plate helpers (e.g. TN-19-SV-1042).
class PlateUtils {
  PlateUtils._();

  static final RegExp _format =
      RegExp(r'^([A-Z]{2})(\d{1,2})([A-Z]{1,3})(\d{1,4})$');

  /// Letters + digits only, upper case: "tn 19-sv 1042" -> "TN19SV1042".
  static String compact(String input) =>
      input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  static bool isValidFormat(String input) =>
      _format.hasMatch(compact(input));

  /// "TN19SV1042" -> "TN-19-SV-1042". Anything that is not a plate is returned
  /// compacted so the security guard can still see exactly what was typed.
  static String format(String input) {
    final c = compact(input);
    final m = _format.firstMatch(c);
    if (m == null) return c;
    return '${m.group(1)}-${m.group(2)}-${m.group(3)}-${m.group(4)}';
  }

  static bool sameVehicle(String a, String b) =>
      compact(a).isNotEmpty && compact(a) == compact(b);

  // Typical OCR confusions, corrected by position.
  static const Map<String, String> _toDigit = {
    'O': '0', 'Q': '0', 'D': '0', 'I': '1', 'L': '1',
    'Z': '2', 'S': '5', 'G': '6', 'B': '8',
  };
  static const Map<String, String> _toLetter = {
    '0': 'O', '1': 'I', '2': 'Z', '5': 'S', '6': 'G', '8': 'B',
  };

  /// Finds the most plausible plate inside noisy OCR text.
  ///
  /// Expected layout: 2 letters (state) + 2 digits (RTO) + 1-3 letters
  /// (series) + 4 digits. Characters are corrected by position (O<->0 etc.),
  /// plates starting with "TN" are preferred, fewer corrections win.
  /// Returns null when nothing plausible is found - the guard then types it.
  static String? extractFromText(String text) {
    final c = compact(text);
    String? best;
    var bestScore = -1;

    for (var i = 0; i < c.length; i++) {
      for (final seriesLen in const [1, 2, 3]) {
        const numLen = 4;
        final len = 4 + seriesLen + numLen;
        if (i + len > c.length) continue;

        final window = c.substring(i, i + len);
        final out = StringBuffer();
        var fixes = 0;
        var ok = true;

        for (var k = 0; k < len; k++) {
          final letterSlot = k < 2 || (k >= 4 && k < 4 + seriesLen);
          final ch = window[k];
          final u = ch.codeUnitAt(0);
          final isLetter = u >= 65 && u <= 90;
          if (letterSlot) {
            if (isLetter) {
              out.write(ch);
            } else {
              final m = _toLetter[ch];
              if (m == null) {
                ok = false;
                break;
              }
              out.write(m);
              fixes++;
            }
          } else {
            if (!isLetter) {
              out.write(ch);
            } else {
              final m = _toDigit[ch];
              if (m == null) {
                ok = false;
                break;
              }
              out.write(m);
              fixes++;
            }
          }
        }
        if (!ok) continue;

        final candidate = out.toString();
        var score = 100 - fixes * 10;
        if (candidate.startsWith('TN')) score += 30;
        if (seriesLen == 2) score += 2;
        if (score > bestScore) {
          bestScore = score;
          best = candidate;
        }
      }
    }
    return best == null ? null : format(best);
  }
}
