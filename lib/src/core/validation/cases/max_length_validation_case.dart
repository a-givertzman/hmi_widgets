import 'package:hmi_core/hmi_core_failure.dart';
import 'package:hmi_core/hmi_core_result.dart';
import 'package:hmi_widgets/src/core/validation/cases/validation_case.dart';
/// 
/// Limit maximum length of valid text.
class MaxLengthValidationCase implements ValidationCase {
  final int _maxLength;
  /// 
  /// Limit maximum length of valid text using [maxLength] value.
  /// 
  /// Usage:
  /// ```dart
  /// Validator(
  ///   cases: [
  ///     MaxLengthValidationCase(10),
  ///   ],
  /// );
  /// ```
  const MaxLengthValidationCase(int maxLength) : 
    assert(maxLength >= 0, 'MaxLength must be greater than or equal to 0'), 
    _maxLength = maxLength;
  //
  @override
  ResultF<void> isSatisfiedBy(String? value) {
    if (value != null && value.length <= _maxLength) {
      return const Ok(null);
    }
    return Err(
      Failure(
        'Too many characters', 
      ),
    );
  }
}