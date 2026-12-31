abstract final class SpokenNumberParser {
  static const _smallNumbers = <String, int>{
    'zero': 0,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
    'இருபது': 20,
    'முப்பது': 30,
    'நாற்பது': 40,
    'ஐம்பது': 50,
    'அறுபது': 60,
    'எழுபது': 70,
    'எண்பது': 80,
    'தொண்ணூறு': 90,
    'இருபத்தொன்று': 21,
    'இருபத்திரண்டு': 22,
    'முப்பத்தொன்று': 31,
    'ஒன்று': 1,
    'ஒரு': 1,
    'இரண்டு': 2,
    'மூன்று': 3,
    'நான்கு': 4,
    'ஐந்து': 5,
    'ஆறு': 6,
    'ஏழு': 7,
    'எட்டு': 8,
    'ஒன்பது': 9,
    'பூஜ்யம்': 0,
    'சுழியம்': 0,
    'பத்து': 10,
    'பதினொன்று': 11,
    'பன்னிரண்டு': 12,
    'பதின்மூன்று': 13,
    'பதினான்கு': 14,
    'பதினைந்து': 15,
    'பதினாறு': 16,
    'பதினேழு': 17,
    'பதினெட்டு': 18,
    'பத்தொன்பது': 19,
  };

  static const _ignoredWords = {
    'and',
    'a',
    'the',
    'is',
    'distance',
    'fare',
    'price',
    'driver',
    'quote',
    'amount',
    'rupee',
    'rupees',
    'rs',
    'kilometer',
    'kilometers',
    'kilometre',
    'kilometres',
    'km',
    'ரூபாய்',
    'ரூபா',
    'தூரம்',
    'கிலோமீட்டர்',
    'கிலோமீட்டர்கள்',
  };

  static double? parse(String phrase) {
    final tamilDigits = phrase.replaceAllMapped(RegExp('[௦-௯]'), (match) {
      return String.fromCharCode(
        '0'.codeUnitAt(0) + match.group(0)!.codeUnitAt(0) - 0x0BE6,
      );
    });
    final cleaned = tamilDigits
        .toLowerCase()
        .replaceAll(',', '')
        .replaceAll(RegExp(r'[^a-z0-9.\u0B80-\u0BFF -]'), ' ')
        .trim();
    final tokens = cleaned
        .split(RegExp(r'[\s-]+'))
        .where((token) => token.isNotEmpty && !_ignoredWords.contains(token))
        .toList();

    final pointIndex = tokens.indexWhere(
      (token) => token == 'point' || token == 'புள்ளி',
    );
    if (pointIndex >= 0) {
      final whole = _parseInteger(tokens.take(pointIndex).toList());
      final decimalDigits = tokens
          .skip(pointIndex + 1)
          .map(_parseDigit)
          .toList();
      if (whole == null ||
          decimalDigits.isEmpty ||
          decimalDigits.any((digit) => digit == null)) {
        return null;
      }
      return double.tryParse('$whole.${decimalDigits.join()}');
    }

    final numeric = RegExp(r'\d+(?:\.\d+)?').firstMatch(cleaned)?.group(0);
    if (numeric != null) return double.tryParse(numeric);
    final integer = _parseInteger(tokens);
    return integer?.toDouble();
  }

  static int? _parseDigit(String token) {
    final digit = int.tryParse(token);
    if (digit != null && digit >= 0 && digit <= 9) return digit;
    final word = _smallNumbers[token];
    return word != null && word >= 0 && word <= 9 ? word : null;
  }

  static int? _parseInteger(List<String> tokens) {
    var total = 0;
    var current = 0;
    for (final token in tokens) {
      final numeric = int.tryParse(token);
      if (numeric != null) {
        current += numeric;
        continue;
      }
      if (token == 'hundred' || token == 'நூறு') {
        current = (current == 0 ? 1 : current) * 100;
        continue;
      }
      if (token == 'thousand' || token == 'ஆயிரம்') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        continue;
      }
      final value = _smallNumbers[token];
      if (value == null) return null;
      current += value;
    }
    return total + current;
  }
}
