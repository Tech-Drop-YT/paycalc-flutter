import '../utils/number_formatter.dart';

/// Result returned by [CalculatorEngine].
class CalculationResult {
  const CalculationResult._({
    this.value,
    this.formattedValue,
    this.errorMessage,
  });

  factory CalculationResult.success(double value) {
    return CalculationResult._(
      value: value,
      formattedValue: NumberFormatter.formatResult(value),
    );
  }

  factory CalculationResult.error(String message) {
    return CalculationResult._(errorMessage: message);
  }

  final double? value;
  final String? formattedValue;
  final String? errorMessage;

  bool get isSuccess => errorMessage == null && value != null;
  bool get isError => errorMessage != null;
}

class _DivisionByZeroException implements Exception {}

class _SyntaxException implements Exception {
  const _SyntaxException(this.message);
  final String message;
}

enum _TokenType {
  number,
  plus,
  minus,
  multiply,
  divide,
  percent,
  leftParen,
  rightParen,
}

class _Token {
  const _Token(this.type, [this.numberValue]);
  final _TokenType type;
  final double? numberValue;
}

/// Pure-Dart recursive-descent mathematical expression evaluator.
///
/// Supports `+`, `-`, `*`/`×`, `/`/`÷`, unary `+`/`-`, postfix `%` (`x / 100`),
/// phone-style percentages for addition/subtraction (`200 + 10%` = `220`),
/// nested parentheses `(...)`, scientific literals, and implicit multiplication
/// such as `2(3+4)` or `(2)(3)`.
class CalculatorEngine {
  CalculatorEngine._();

  static const Set<String> _operators = {'+', '-', '×', '*', '÷', '/'};

  /// Evaluates [expression] and returns a structured [CalculationResult].
  ///
  /// When [autoCloseParentheses] is true, missing trailing `)` tokens are
  /// implicitly closed so live-preview can show partial parenthesized input.
  static CalculationResult evaluate(
    String expression, {
    bool autoCloseParentheses = false,
  }) {
    final trimmed = expression.trim();
    if (trimmed.isEmpty) {
      return CalculationResult.error('Empty expression');
    }

    try {
      final tokens =
          _tokenize(trimmed, autoCloseParentheses: autoCloseParentheses);
      if (tokens.isEmpty) {
        return CalculationResult.error('Empty expression');
      }
      final parser = _Parser(tokens);
      final value = parser.parseExpression();
      if (!parser.isAtEnd) {
        return CalculationResult.error('Invalid expression');
      }
      if (!value.isFinite) {
        return CalculationResult.error('Result out of range');
      }
      return CalculationResult.success(value == 0 ? 0.0 : value);
    } on _DivisionByZeroException {
      return CalculationResult.error('Cannot divide by zero');
    } on _SyntaxException catch (e) {
      return CalculationResult.error(e.message);
    } catch (_) {
      return CalculationResult.error('Invalid expression');
    }
  }

  /// Evaluates [expression] for live preview while the user is still typing.
  ///
  /// Returns `null` if the expression is incomplete (for example ending in an
  /// operator) or empty, and returns an error [CalculationResult] only for real
  /// math errors such as division by zero.
  static CalculationResult? preview(String expression) {
    final trimmed = expression.trim();
    if (trimmed.isEmpty) return null;

    final lastChar = trimmed[trimmed.length - 1];
    if (_operators.contains(lastChar) || lastChar == '(' || lastChar == '.') {
      return null;
    }

    // Do not show a live preview for a bare single number without operators or %.
    final hasOperatorOrPercent = RegExp(r'[+\-×*÷/%()]').hasMatch(
      trimmed.startsWith('-') ? trimmed.substring(1) : trimmed,
    );
    if (!hasOperatorOrPercent) return null;

    final result = evaluate(trimmed, autoCloseParentheses: true);
    if (result.isError && result.errorMessage != 'Cannot divide by zero') {
      return null;
    }
    return result;
  }

  /// Toggles the sign (+/-) of the trailing number or parenthesized group.
  static String toggleSign(String expression) {
    if (expression.isEmpty) return '-';

    // If expression ends with a wrapped negative like `(-25)`, unwrap to `25`.
    final wrappedMatch = RegExp(r'\(-(\d*\.?\d+)\)$').firstMatch(expression);
    if (wrappedMatch != null) {
      return expression.substring(0, wrappedMatch.start) +
          wrappedMatch.group(1)!;
    }

    // If the entire expression is just `-123`, remove leading `-`.
    if (RegExp(r'^-\d*\.?\d+$').hasMatch(expression)) {
      return expression.substring(1);
    }

    // Match trailing number token.
    final numberMatch = RegExp(r'(\d*\.?\d+)$').firstMatch(expression);
    if (numberMatch != null) {
      final prefix = expression.substring(0, numberMatch.start);
      final number = numberMatch.group(1)!;
      if (prefix.isEmpty) {
        return '-$number';
      }
      return '$prefix(-$number)';
    }

    // If ending with an operator or `(`, start a negative number.
    final lastChar = expression[expression.length - 1];
    if (_operators.contains(lastChar) || lastChar == '(') {
      return '$expression(-';
    }

    return expression;
  }

  /// Returns true if [char] is an arithmetic operator symbol.
  static bool isOperator(String char) => _operators.contains(char);

  static List<_Token> _tokenize(
    String input, {
    required bool autoCloseParentheses,
  }) {
    final sanitized =
        input.replaceAll(',', '').replaceAll(' ', '').replaceAll('−', '-');
    final tokens = <_Token>[];
    var i = 0;
    var openParens = 0;

    while (i < sanitized.length) {
      final ch = sanitized[i];

      if (_isDigit(ch) || ch == '.') {
        final start = i;
        var dotCount = 0;
        while (i < sanitized.length &&
            (_isDigit(sanitized[i]) || sanitized[i] == '.')) {
          if (sanitized[i] == '.') {
            dotCount++;
            if (dotCount > 1) {
              throw const _SyntaxException('Invalid decimal number');
            }
          }
          i++;
        }

        // Support scientific notation such as `1.5e+12` or `2e-4`.
        if (i < sanitized.length &&
            (sanitized[i] == 'e' || sanitized[i] == 'E')) {
          i++;
          if (i < sanitized.length &&
              (sanitized[i] == '+' || sanitized[i] == '-')) {
            i++;
          }
          final expDigitsStart = i;
          while (i < sanitized.length && _isDigit(sanitized[i])) {
            i++;
          }
          if (i == expDigitsStart) {
            throw const _SyntaxException('Invalid exponent');
          }
        }

        final rawNumber = sanitized.substring(start, i);
        if (rawNumber == '.') {
          throw const _SyntaxException('Invalid decimal number');
        }
        final parsed = double.tryParse(rawNumber);
        if (parsed == null) {
          throw const _SyntaxException('Invalid number');
        }
        tokens.add(_Token(_TokenType.number, parsed));
        continue;
      }

      switch (ch) {
        case '+':
          tokens.add(const _Token(_TokenType.plus));
          break;
        case '-':
          tokens.add(const _Token(_TokenType.minus));
          break;
        case '*':
        case '×':
          tokens.add(const _Token(_TokenType.multiply));
          break;
        case '/':
        case '÷':
          tokens.add(const _Token(_TokenType.divide));
          break;
        case '%':
          tokens.add(const _Token(_TokenType.percent));
          break;
        case '(':
          openParens++;
          tokens.add(const _Token(_TokenType.leftParen));
          break;
        case ')':
          openParens--;
          if (openParens < 0) {
            throw const _SyntaxException('Mismatched parentheses');
          }
          tokens.add(const _Token(_TokenType.rightParen));
          break;
        default:
          throw _SyntaxException('Unexpected character: $ch');
      }
      i++;
    }

    if (openParens > 0) {
      if (!autoCloseParentheses) {
        throw const _SyntaxException('Unclosed parentheses');
      }
      for (var p = 0; p < openParens; p++) {
        tokens.add(const _Token(_TokenType.rightParen));
      }
    }

    return tokens;
  }

  static bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}

class _Parser {
  _Parser(this.tokens);

  final List<_Token> tokens;
  int _index = 0;

  /// True when the factor parsed last ended with a `%` postfix.
  bool _lastFactorPercent = false;

  /// True when the term parsed last was a single percentage factor (`10%`).
  bool _lastTermPercent = false;

  bool get isAtEnd => _index >= tokens.length;

  _Token get _current => tokens[_index];

  double parseExpression() {
    var left = _parseTerm();
    while (!isAtEnd &&
        (_current.type == _TokenType.plus ||
            _current.type == _TokenType.minus)) {
      final op = _current.type;
      _index++;
      var right = _parseTerm();
      // Phone-style percentage: `a + b%` adds b percent of a.
      if (_lastTermPercent) {
        right = left * right;
      }
      left = op == _TokenType.plus ? left + right : left - right;
    }
    return left;
  }

  double _parseTerm() {
    var left = _parseUnary();
    var isPercent = _lastFactorPercent;
    while (!isAtEnd) {
      final type = _current.type;
      if (type == _TokenType.multiply ||
          type == _TokenType.divide ||
          type == _TokenType.leftParen ||
          type == _TokenType.number) {
        isPercent = false;
      }
      if (type == _TokenType.multiply) {
        _index++;
        left *= _parseUnary();
      } else if (type == _TokenType.divide) {
        _index++;
        final divisor = _parseUnary();
        if (divisor == 0) {
          throw _DivisionByZeroException();
        }
        left /= divisor;
      } else if (type == _TokenType.leftParen || type == _TokenType.number) {
        // Implicit multiplication (e.g. `2(3+4)` or `(2)(3)` or `50%200`).
        left *= _parseUnary();
      } else {
        break;
      }
    }
    _lastTermPercent = isPercent;
    return left;
  }

  double _parseUnary() {
    if (isAtEnd) {
      throw const _SyntaxException('Unexpected end of expression');
    }
    if (_current.type == _TokenType.plus) {
      _index++;
      return _parseUnary();
    }
    if (_current.type == _TokenType.minus) {
      _index++;
      return -_parseUnary();
    }
    return _parsePostfix();
  }

  double _parsePostfix() {
    var value = _parsePrimary();
    var percent = false;
    while (!isAtEnd && _current.type == _TokenType.percent) {
      _index++;
      value /= 100.0;
      percent = true;
    }
    _lastFactorPercent = percent;
    return value;
  }

  double _parsePrimary() {
    if (isAtEnd) {
      throw const _SyntaxException('Unexpected end of expression');
    }
    final token = _current;
    if (token.type == _TokenType.number) {
      _index++;
      return token.numberValue!;
    }
    if (token.type == _TokenType.leftParen) {
      _index++;
      if (!isAtEnd && _current.type == _TokenType.rightParen) {
        throw const _SyntaxException('Empty parentheses');
      }
      final value = parseExpression();
      if (isAtEnd || _current.type != _TokenType.rightParen) {
        throw const _SyntaxException('Missing closing parenthesis');
      }
      _index++;
      return value;
    }
    throw const _SyntaxException('Expected number or "("');
  }
}
