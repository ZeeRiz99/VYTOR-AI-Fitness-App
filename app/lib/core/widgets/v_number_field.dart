import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';

/// Numeric text field with a unit suffix. Reports the parsed value (or null
/// for empty / unparsable input) on every change; the parent validates.
class VNumberField extends StatefulWidget {
  const VNumberField({
    required this.label,
    required this.onChanged,
    super.key,
    this.initial,
    this.suffix,
    this.hint,
    this.errorText,
    this.decimals = true,
    this.textInputAction = TextInputAction.next,
  });

  final String label;
  final String? suffix;
  final String? hint;
  final String? errorText;

  /// Initial value; pass a new [key] to reset the field (e.g. on unit change).
  final num? initial;
  final bool decimals;
  final TextInputAction textInputAction;
  final ValueChanged<double?> onChanged;

  @override
  State<VNumberField> createState() => _VNumberFieldState();
}

class _VNumberFieldState extends State<VNumberField> {
  late final TextEditingController _controller = TextEditingController(
    text: _format(widget.initial),
  );

  String _format(num? v) {
    if (v == null) return '';
    if (!widget.decimals) return v.round().toString();
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      style: context.type.body,
      keyboardType: TextInputType.numberWithOptions(decimal: widget.decimals),
      textInputAction: widget.textInputAction,
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          widget.decimals ? RegExp(r'^\d{0,3}([.,]\d?)?') : RegExp(r'^\d{0,3}'),
        ),
      ],
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        suffixText: widget.suffix,
        errorText: widget.errorText,
        errorMaxLines: 3,
      ),
      onChanged: (text) =>
          widget.onChanged(double.tryParse(text.replaceAll(',', '.'))),
    );
  }
}
