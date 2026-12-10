import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/engines/calculator_engine.dart';
import '../../core/models/calculation_history_item.dart';
import '../../shared/widgets/bento_card.dart';
import 'widgets/calculator_keypad.dart';

/// Tab 1: Smart Calculator with live expression preview and local history.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.onSaveCalculation,
    this.selectedHistoryItem,
    this.onHistoryItemConsumed,
  });

  final Future<void> Function(CalculationHistoryItem item) onSaveCalculation;
  final CalculationHistoryItem? selectedHistoryItem;
  final VoidCallback? onHistoryItemConsumed;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expression = '';
  String? _errorMessage;
  bool _justEvaluated = false;

  @override
  void didUpdateWidget(covariant CalculatorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.selectedHistoryItem;
    if (incoming != null && incoming != oldWidget.selectedHistoryItem) {
      setState(() {
        _expression = incoming.result.replaceAll(',', '');
        _errorMessage = null;
        _justEvaluated = false;
      });
      widget.onHistoryItemConsumed?.call();
    }
  }

  void _onDigitOrDot(String token) {
    setState(() {
      _errorMessage = null;
      if (_justEvaluated) {
        _expression = token == '.' ? '0.' : (token == '00' ? '0' : token);
        _justEvaluated = false;
        return;
      }

      if (token == '.') {
        final trailing = RegExp(r'(\d*\.?\d+)$').firstMatch(_expression);
        if (trailing != null && trailing.group(0)!.contains('.')) {
          return;
        }
        if (_expression.isEmpty ||
            CalculatorEngine.isOperator(
              _expression[_expression.length - 1],
            ) ||
            _expression.endsWith('(')) {
          _expression += '0.';
        } else {
          _expression += '.';
        }
        return;
      }

      if (token == '00' &&
          (_expression.isEmpty ||
              CalculatorEngine.isOperator(
                _expression[_expression.length - 1],
              ) ||
              _expression.endsWith('('))) {
        _expression += '0';
        return;
      }

      _expression += token;
    });
  }

  void _onOperator(String op) {
    setState(() {
      _errorMessage = null;
      _justEvaluated = false;

      if (_expression.isEmpty) {
        if (op == '-') {
          _expression = '-';
        }
        return;
      }

      final lastChar = _expression[_expression.length - 1];
      if (lastChar == '(' && op != '-') {
        return;
      }

      if (CalculatorEngine.isOperator(lastChar)) {
        // Avoid replacing a lone leading `-` with `*` or `/`.
        if (_expression.length == 1 && op != '-') {
          return;
        }
        _expression = _expression.substring(0, _expression.length - 1) + op;
        return;
      }

      _expression += op;
    });
  }

  void _onParenthesis(String paren) {
    setState(() {
      _errorMessage = null;
      if (_justEvaluated) {
        if (paren == '(') {
          _expression = '$_expression×(';
        }
        _justEvaluated = false;
        return;
      }

      if (paren == ')') {
        final opens = '('.allMatches(_expression).length;
        final closes = ')'.allMatches(_expression).length;
        if (opens <= closes) return;
        if (_expression.isEmpty ||
            _expression.endsWith('(') ||
            CalculatorEngine.isOperator(
              _expression[_expression.length - 1],
            )) {
          return;
        }
      }

      _expression += paren;
    });
  }

  void _onPercent() {
    setState(() {
      _errorMessage = null;
      _justEvaluated = false;
      if (_expression.isEmpty) return;
      final lastChar = _expression[_expression.length - 1];
      if (CalculatorEngine.isOperator(lastChar) || lastChar == '(') {
        return;
      }
      _expression += '%';
    });
  }

  void _onClearAll() {
    setState(() {
      _expression = '';
      _errorMessage = null;
      _justEvaluated = false;
    });
  }

  void _onBackspace() {
    setState(() {
      _errorMessage = null;
      _justEvaluated = false;
      if (_expression.isNotEmpty) {
        _expression = _expression.substring(0, _expression.length - 1);
      }
    });
  }

  void _onToggleSign() {
    setState(() {
      _errorMessage = null;
      _justEvaluated = false;
      _expression = CalculatorEngine.toggleSign(_expression);
    });
  }

  Future<void> _onEquals() async {
    if (_expression.trim().isEmpty) return;

    final result = CalculatorEngine.evaluate(
      _expression,
      autoCloseParentheses: true,
    );

    if (result.isError) {
      setState(() {
        _errorMessage = result.errorMessage;
      });
      return;
    }

    final formatted = result.formattedValue!;
    final originalExpr = _expression;

    setState(() {
      _errorMessage = null;
      _expression = formatted.replaceAll(',', '');
      _justEvaluated = true;
    });

    await widget.onSaveCalculation(
      CalculationHistoryItem(
        expression: originalExpr,
        result: formatted,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> _copyDisplay(String text) async {
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Result copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final preview = CalculatorEngine.preview(_expression);

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Leave room at bottom for the floating pill navigation bar.
          const bottomNavClearance = 88.0;
          final availableHeight = constraints.maxHeight - bottomNavClearance;
          final isCompactHeight = availableHeight < 460;

          final content = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding:
                    const EdgeInsets.fromLTRB(16, 8, 16, bottomNavClearance),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isCompactHeight)
                      SizedBox(
                        height: 145,
                        child: _DisplayPanel(
                          expression: _expression,
                          preview: preview,
                          errorMessage: _errorMessage,
                          onCopy: _copyDisplay,
                        ),
                      )
                    else
                      Expanded(
                        flex: 32,
                        child: _DisplayPanel(
                          expression: _expression,
                          preview: preview,
                          errorMessage: _errorMessage,
                          onCopy: _copyDisplay,
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (isCompactHeight)
                      SizedBox(
                        height: 330,
                        child: CalculatorKeypad(
                          onDigitOrDot: _onDigitOrDot,
                          onOperator: _onOperator,
                          onParenthesis: _onParenthesis,
                          onPercent: _onPercent,
                          onClearAll: _onClearAll,
                          onBackspace: _onBackspace,
                          onToggleSign: _onToggleSign,
                          onEquals: _onEquals,
                        ),
                      )
                    else
                      Expanded(
                        flex: 68,
                        child: CalculatorKeypad(
                          onDigitOrDot: _onDigitOrDot,
                          onOperator: _onOperator,
                          onParenthesis: _onParenthesis,
                          onPercent: _onPercent,
                          onClearAll: _onClearAll,
                          onBackspace: _onBackspace,
                          onToggleSign: _onToggleSign,
                          onEquals: _onEquals,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );

          if (isCompactHeight) {
            return SingleChildScrollView(child: content);
          }
          return content;
        },
      ),
    );
  }
}

class _DisplayPanel extends StatelessWidget {
  const _DisplayPanel({
    required this.expression,
    required this.preview,
    required this.errorMessage,
    required this.onCopy,
  });

  final String expression;
  final CalculationResult? preview;
  final String? errorMessage;
  final Future<void> Function(String) onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final String previewText;
    final bool isErrorPreview;
    if (errorMessage != null) {
      previewText = errorMessage!;
      isErrorPreview = true;
    } else if (preview != null && preview!.isError) {
      previewText = preview!.errorMessage!;
      isErrorPreview = true;
    } else if (preview != null && preview!.isSuccess) {
      previewText = '= ${preview!.formattedValue}';
      isErrorPreview = false;
    } else {
      previewText = '';
      isErrorPreview = false;
    }

    final copyTarget = preview?.formattedValue ?? expression;

    return BentoCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Smart Calculator',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (copyTarget.isNotEmpty)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onCopy(copyTarget),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Copy',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomRight,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: SelectableText(
                  expression.isEmpty ? '0' : expression,
                  maxLines: 1,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5,
                    color: expression.isEmpty
                        ? theme.colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.45)
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 28,
            child: Align(
              alignment: Alignment.centerRight,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: previewText.isEmpty
                    ? const SizedBox.shrink()
                    : SingleChildScrollView(
                        key: ValueKey(previewText),
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Text(
                          previewText,
                          maxLines: 1,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isErrorPreview
                                ? const Color(0xFFF43F5E)
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
