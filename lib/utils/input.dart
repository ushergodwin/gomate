import 'package:flutter/services.dart';

class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Allow deletion
    if (oldValue.text.length > newValue.text.length) {
      return newValue;
    }

    String text = newValue.text;

    // Handle Ugandan phone number formatting
    if (text.isEmpty) {
      return newValue;
    }

    // If user starts with 0, replace with +256
    if (text.startsWith('0') && text.length <= 1) {
      return const TextEditingValue(
        text: '+256',
        selection: TextSelection.collapsed(offset: 4),
      );
    }

    // If user enters 7 as first digit (after country code), format as +2567...
    if (text.length == 1 && text == '7') {
      return const TextEditingValue(
        text: '+2567',
        selection: TextSelection.collapsed(offset: 5),
      );
    }

    // Ensure the number starts with +256 if it doesn't already
    if (!text.startsWith('+256') && !text.startsWith('256')) {
      // Don't auto-format if user is typing something else intentionally
      if (text.length > 3) {
        return newValue;
      }
    }

    // Limit total length to country code + 9 digits (standard Ugandan number)
    if (text.startsWith('+256') && text.length > 13) {
      return oldValue;
    }

    if (text.startsWith('256') && text.length > 12) {
      return oldValue;
    }

    return newValue;
  }
}

class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Remove any existing spaces
    String digitsOnly = newValue.text.replaceAll(' ', '');
    String formatted = '';

    for (int i = 0; i < digitsOnly.length; i++) {
      if (i > 0 && i % 4 == 0) {
        formatted += ' '; // Add a space after every 4 digits
      }
      formatted += digitsOnly[i];
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
