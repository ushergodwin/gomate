class PhoneFormatter {
  /// Formats a phone number to the standard format +256XXXXXXXXX
  /// Handles various input formats:
  /// - 0782033409
  /// - 782033409
  /// - +256708233409
  /// - 256782033409
  static String formatPhoneNumber(String phoneNumber) {
    // Remove any non-digit characters except +
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    // If number starts with +, remove it for processing
    bool hasPlus = cleaned.startsWith('+');
    if (hasPlus) {
      cleaned = cleaned.substring(1);
    }

    // Handle different number formats
    if (cleaned.startsWith('256')) {
      // Already in international format without +
      return '+$cleaned';
    } else if (cleaned.startsWith('0')) {
      // Local format with leading 0
      return '+256${cleaned.substring(1)}';
    } else if (cleaned.length == 9) {
      // Local format without leading 0
      return '+256$cleaned';
    } else if (cleaned.length == 12 && cleaned.startsWith('256')) {
      // International format without +
      return '+$cleaned';
    }

    // If none of the above formats match, return the original with +
    return hasPlus ? phoneNumber : '+$cleaned';
  }
}
