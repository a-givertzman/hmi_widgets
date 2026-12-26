import 'package:hmi_core/hmi_core_failure.dart';
import 'package:hmi_core/hmi_core_result.dart';
import 'package:hmi_widgets/src/core/validation/cases/validation_case.dart';
/// 
/// Limit minimum length of valid text.
class MinLengthValidationCase implements ValidationCase {
  final int _minLength;
  /// 
  /// Limit minimum length of valid text using [minLength] value.
  /// 
  /// Usage:
  /// ```dart
  /// Validator(
  ///   cases: [
  ///     MinLengthValidationCase(3),
  ///   ],
  /// );
  /// ```
  const MinLengthValidationCase(int minLength) : 
    assert(minLength >= 0, 'MinLength must be greater than or equal to 0'),
    _minLength = minLength;
  //
  @override
  ResultF<void> isSatisfiedBy(String? value) {
    if (value != null && value.length >= _minLength) {
      return const Ok(null);
    }
    return Err(
      Failure(
        'Too few characters', 
      ),
    );
  }
}