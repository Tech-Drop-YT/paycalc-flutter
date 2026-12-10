import 'dart:convert';

/// Represents a single saved calculation in local history.
class CalculationHistoryItem {
  const CalculationHistoryItem({
    required this.expression,
    required this.result,
    required this.timestampMs,
  });

  factory CalculationHistoryItem.fromJson(Map<String, dynamic> json) {
    return CalculationHistoryItem(
      expression: json['expression'] as String? ?? '',
      result: json['result'] as String? ?? '',
      timestampMs: json['timestampMs'] as int? ?? 0,
    );
  }

  final String expression;
  final String result;
  final int timestampMs;

  Map<String, dynamic> toJson() => {
        'expression': expression,
        'result': result,
        'timestampMs': timestampMs,
      };

  static List<CalculationHistoryItem> decodeList(String raw) {
    if (raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CalculationHistoryItem.fromJson)
          .where((item) => item.expression.isNotEmpty && item.result.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String encodeList(List<CalculationHistoryItem> items) {
    return jsonEncode(items.map((item) => item.toJson()).toList());
  }
}
