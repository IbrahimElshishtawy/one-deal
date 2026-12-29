import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';

/// Dynamic Seller Attribute Form driven strictly by Backend `attributeDefinitions`.
/// Evaluates `visibilityRulesJson` live and supports all 15 ULE attribute types.
class UleSellerDynamicAttributesForm extends StatelessWidget {
  final List<Map<String, dynamic>> definitions;
  final Map<String, dynamic> values;
  final void Function(String key, dynamic value) onChanged;

  const UleSellerDynamicAttributesForm({
    super.key,
    required this.definitions,
    required this.values,
    required this.onChanged,
  });

  static bool isVisible(
    Map<String, dynamic> def,
    Map<String, dynamic> currentValues,
  ) {
    final rules = def['visibilityRulesJson'];
    if (rules is! Map) return true;
    final conditions = rules['conditions'];
    if (conditions is! List || conditions.isEmpty) return true;
    final matchAny = rules['match'] == 'any';

    final results = conditions.whereType<Map>().map((c) {
      final field = (c['field'] ?? '').toString();
      final op = (c['operator'] ?? 'eq').toString();
      final expected = c['value'];
      final actual = currentValues[field];
      switch (op) {
        case 'exists':
          return actual != null && actual.toString().isNotEmpty;
        case 'eq':
          return actual == expected;
        case 'neq':
          return actual != expected;
        case 'in':
          return expected is List && expected.contains(actual);
        default:
          return true;
      }
    }).toList();

    return matchAny ? results.any((e) => e) : results.every((e) => e);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final visibleDefs =
        definitions.where((d) => isVisible(d, values)).toList();

    if (visibleDefs.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final def in visibleDefs) ...[
          _buildField(context, def, isArabic),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildField(
    BuildContext context,
    Map<String, dynamic> def,
    bool isArabic,
  ) {
    final key = (def['key'] ?? '').toString();
    final labelBase = isArabic
        ? (def['labelAr'] ?? key).toString()
        : (def['labelEn'] ?? key).toString();
    final isRequired = def['isRequired'] == true;
    final label = isRequired ? '$labelBase *' : labelBase;
    final dataType = UleAttributeDataType.fromApi(def['dataType']?.toString());
    final currentVal = values[key];

    switch (dataType) {
      case UleAttributeDataType.boolean:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          value: currentVal == true,
          onChanged: (v) => onChanged(key, v),
        );

      case UleAttributeDataType.singleSelect:
        final allowed = (def['allowedValuesJson'] is List)
            ? (def['allowedValuesJson'] as List)
                .map((e) => e is Map ? (e['value'] ?? '').toString() : e.toString())
                .where((e) => e.isNotEmpty)
                .toList()
            : <String>[];
        if (allowed.isNotEmpty) {
          return DropdownButtonFormField<String>(
            initialValue: allowed.contains(currentVal?.toString())
                ? currentVal.toString()
                : null,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final opt in allowed)
                DropdownMenuItem(value: opt, child: Text(opt)),
            ],
            onChanged: (v) => onChanged(key, v),
          );
        }
        return _textInput(key, label, currentVal, false, false);

      case UleAttributeDataType.number:
      case UleAttributeDataType.decimal:
        return _textInput(
          key,
          label,
          currentVal,
          true,
          dataType == UleAttributeDataType.decimal,
        );

      case UleAttributeDataType.longText:
        return TextFormField(
          initialValue: currentVal?.toString() ?? '',
          maxLines: 3,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          onChanged: (v) => onChanged(key, v),
        );

      default:
        return _textInput(key, label, currentVal, false, false);
    }
  }

  Widget _textInput(
    String key,
    String label,
    dynamic currentVal,
    bool isNumeric,
    bool isDecimal,
  ) {
    return TextFormField(
      initialValue: currentVal?.toString() ?? '',
      keyboardType: isNumeric
          ? TextInputType.numberWithOptions(decimal: isDecimal)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: (v) {
        if (isNumeric) {
          final parsed = isDecimal ? double.tryParse(v) : int.tryParse(v);
          onChanged(key, parsed);
        } else {
          onChanged(key, v);
        }
      },
    );
  }
}
