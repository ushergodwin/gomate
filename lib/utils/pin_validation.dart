/// Utility class for validating wallet PINs
class PinValidation {
  /// Validates a PIN according to security rules:
  /// 1. Must be exactly 5 digits
  /// 2. Digits cannot follow each other sequentially (e.g., 12345, 54321)
  /// 3. A digit cannot repeat more than twice in a row (e.g., 22244, 11123)
  static String? validatePin(String pin) {
    // Check if PIN is exactly 5 digits
    if (pin.length != 5) {
      return 'PIN must be exactly 5 digits';
    }

    // Check if PIN contains only numbers
    if (!RegExp(r'^\d+$').hasMatch(pin)) {
      return 'PIN must contain only numbers';
    }

    // Check for sequential digits (ascending or descending)
    if (_hasSequentialDigits(pin)) {
      return 'PIN digits cannot follow each other sequentially';
    }

    // Check for more than 2 consecutive same digits
    if (_hasRepeatingDigits(pin)) {
      return 'A digit cannot repeat more than twice in a row';
    }

    return null; // PIN is valid
  }

  /// Checks if PIN has sequential digits (e.g., 12345, 54321, 23456)
  static bool _hasSequentialDigits(String pin) {
    final digits = pin.split('').map((d) => int.parse(d)).toList();

    // Check for ascending sequence (e.g., 12345)
    bool isAscending = true;
    for (int i = 1; i < digits.length; i++) {
      if (digits[i] != digits[i - 1] + 1) {
        isAscending = false;
        break;
      }
    }

    // Check for descending sequence (e.g., 54321)
    bool isDescending = true;
    for (int i = 1; i < digits.length; i++) {
      if (digits[i] != digits[i - 1] - 1) {
        isDescending = false;
        break;
      }
    }

    return isAscending || isDescending;
  }

  /// Checks if PIN has more than 2 consecutive same digits (e.g., 22244, 11123)
  static bool _hasRepeatingDigits(String pin) {
    final digits = pin.split('');

    int consecutiveCount = 1;
    for (int i = 1; i < digits.length; i++) {
      if (digits[i] == digits[i - 1]) {
        consecutiveCount++;
        if (consecutiveCount > 2) {
          return true; // Found more than 2 consecutive same digits
        }
      } else {
        consecutiveCount = 1; // Reset counter when digit changes
      }
    }

    return false;
  }
}

