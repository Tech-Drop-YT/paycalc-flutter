import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

enum KeypadButtonKind { number, utility, operator, equals }

/// Responsive keypad for [CalculatorScreen] supporting all required operators.
class CalculatorKeypad extends StatelessWidget {
  const CalculatorKeypad({
    super.key,
    required this.onDigitOrDot,
    required this.onOperator,
    required this.onParenthesis,
    required this.onPercent,
    required this.onClearAll,
    required this.onBackspace,
    required this.onToggleSign,
    required this.onEquals,
  });

  final ValueChanged<String> onDigitOrDot;
  final ValueChanged<String> onOperator;
  final ValueChanged<String> onParenthesis;
  final VoidCallback onPercent;
  final VoidCallback onClearAll;
  final VoidCallback onBackspace;
  final VoidCallback onToggleSign;
  final VoidCallback onEquals;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Dedicated parentheses strip so both `(` and `)` are one tap away.
        SizedBox(
          height: 40,
          child: Row(
            children: [
              Expanded(
                child: _ParenChip(
                  label: '(',
                  onTap: () => onParenthesis('('),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ParenChip(
                  label: ')',
                  onTap: () => onParenthesis(')'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ParenChip(
                  label: '%',
                  onTap: onPercent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ParenChip(
                  label: '00',
                  onTap: () => onDigitOrDot('00'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Column(
            children: [
              _buildRow([
                _KeySpec(
                  label: 'AC',
                  kind: KeypadButtonKind.utility,
                  onTap: onClearAll,
                ),
                _KeySpec(
                  icon: Icons.backspace_outlined,
                  semanticLabel: 'Backspace',
                  kind: KeypadButtonKind.utility,
                  onTap: onBackspace,
                ),
                _KeySpec(
                  label: '+/-',
                  kind: KeypadButtonKind.utility,
                  onTap: onToggleSign,
                ),
                _KeySpec(
                  label: '÷',
                  kind: KeypadButtonKind.operator,
                  onTap: () => onOperator('÷'),
                ),
              ]),
              const SizedBox(height: 10),
              _buildRow([
                _KeySpec(
                  label: '7',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('7'),
                ),
                _KeySpec(
                  label: '8',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('8'),
                ),
                _KeySpec(
                  label: '9',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('9'),
                ),
                _KeySpec(
                  label: '×',
                  kind: KeypadButtonKind.operator,
                  onTap: () => onOperator('×'),
                ),
              ]),
              const SizedBox(height: 10),
              _buildRow([
                _KeySpec(
                  label: '4',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('4'),
                ),
                _KeySpec(
                  label: '5',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('5'),
                ),
                _KeySpec(
                  label: '6',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('6'),
                ),
                _KeySpec(
                  label: '-',
                  kind: KeypadButtonKind.operator,
                  onTap: () => onOperator('-'),
                ),
              ]),
              const SizedBox(height: 10),
              _buildRow([
                _KeySpec(
                  label: '1',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('1'),
                ),
                _KeySpec(
                  label: '2',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('2'),
                ),
                _KeySpec(
                  label: '3',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('3'),
                ),
                _KeySpec(
                  label: '+',
                  kind: KeypadButtonKind.operator,
                  onTap: () => onOperator('+'),
                ),
              ]),
              const SizedBox(height: 10),
              _buildRow([
                _KeySpec(
                  label: '%',
                  kind: KeypadButtonKind.number,
                  onTap: onPercent,
                ),
                _KeySpec(
                  label: '0',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('0'),
                ),
                _KeySpec(
                  label: '.',
                  kind: KeypadButtonKind.number,
                  onTap: () => onDigitOrDot('.'),
                ),
                _KeySpec(
                  label: '=',
                  kind: KeypadButtonKind.equals,
                  onTap: onEquals,
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow(List<_KeySpec> keys) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: _CalcButton(spec: keys[i])),
          ],
        ],
      ),
    );
  }
}

class _KeySpec {
  const _KeySpec({
    this.label,
    this.icon,
    this.semanticLabel,
    required this.kind,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final String? semanticLabel;
  final KeypadButtonKind kind;
  final VoidCallback onTap;
}

class _ParenChip extends StatelessWidget {
  const _ParenChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _CalcButton extends StatefulWidget {
  const _CalcButton({required this.spec});

  final _KeySpec spec;

  @override
  State<_CalcButton> createState() => _CalcButtonState();
}

class _CalcButtonState extends State<_CalcButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final Color bg;
    final Color fg;
    switch (widget.spec.kind) {
      case KeypadButtonKind.number:
        bg = isDark ? const Color(0xFF1E293B) : Colors.white;
        fg = theme.colorScheme.onSurface;
        break;
      case KeypadButtonKind.utility:
        bg = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
        fg = widget.spec.label == 'AC'
            ? const Color(0xFFF43F5E)
            : theme.colorScheme.onSurface;
        break;
      case KeypadButtonKind.operator:
        bg = AppTheme.emeraldAccent.withValues(alpha: isDark ? 0.18 : 0.14);
        fg = theme.colorScheme.primary;
        break;
      case KeypadButtonKind.equals:
        bg = AppTheme.emeraldAccent;
        fg = const Color(0xFF052E16);
        break;
    }

    return Semantics(
      button: true,
      label: widget.spec.semanticLabel ?? widget.spec.label,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onHighlightChanged: (value) {
              if (_pressed != value) {
                setState(() => _pressed = value);
              }
            },
            onTap: widget.spec.onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: widget.spec.kind == KeypadButtonKind.number && !isDark
                    ? Border.all(color: AppTheme.lightBorder)
                    : null,
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: widget.spec.icon != null
                    ? Icon(widget.spec.icon, color: fg, size: 22)
                    : Text(
                        widget.spec.label ?? '',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: fg,
                          fontWeight:
                              widget.spec.kind == KeypadButtonKind.equals ||
                                      widget.spec.kind ==
                                          KeypadButtonKind.operator
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
