import '../api/api_exception.dart';
import '../l10n/fa.dart';

/// Maps an API failure onto a form: a general message plus per-field errors
/// taken from the envelope's `errors` object.
class FormErrors {
  const FormErrors({this.general, this.fields = const {}});

  static const empty = FormErrors();

  /// Builds errors from any thrown object. [knownFields] are the fields the
  /// form displays; validation messages for other keys are appended to the
  /// general message so nothing is silently dropped.
  factory FormErrors.from(Object error, {Set<String> knownFields = const {}}) {
    if (error is! ApiException) return const FormErrors(general: S.errUnknown);
    final fields = <String, String>{};
    final extra = <String>[];
    error.fieldErrors.forEach((key, messages) {
      if (messages.isEmpty) return;
      // Nested keys such as `tiers.0.name` map to their root field.
      final root = key.split('.').first;
      if (knownFields.contains(key)) {
        fields[key] = messages.first;
      } else if (knownFields.contains(root)) {
        fields.putIfAbsent(root, () => messages.first);
      } else {
        extra.addAll(messages);
      }
    });
    final general = <String>{
      if (fields.isEmpty || extra.isNotEmpty) error.message,
      ...extra,
    }.join('\n');
    return FormErrors(
      general: general.isEmpty ? null : general,
      fields: fields,
    );
  }

  final String? general;
  final Map<String, String> fields;

  String? operator [](String field) => fields[field];

  bool get isEmpty => general == null && fields.isEmpty;
}
