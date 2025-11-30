// function that returns a number with commas
import 'dart:math';

import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';

String numberWithCommas(dynamic number) {
  if (number == null) return '0.00';
  return number.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
}

String formatCurrency(dynamic number) {
  if (number == null) return '0.00';
  return number.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
}

// ignore: non_constant_identifier_names
String genRandomUuidV4() {
  return const Uuid().v4();
}

// random password generator
String randomPassword() {
  return 'FeTe@2025#${DateTime.now().millisecondsSinceEpoch}';
}

String generateOtp() {
  final random = Random();
  return (100000 + (DateTime.now().millisecond * random.nextInt(900)) % 900000)
      .toString();
}

/// Normalizes a phone number and returns a list of possible formats to try
/// when looking up users in the database.
///
/// This helps with matching phone numbers that might be stored in different formats:
/// - Original format as entered
/// - With "0" prefix (e.g., 0771234567)
/// - With "256" prefix (e.g., 256771234567)
/// - With "+256" prefix (e.g., +256771234567)
///
/// @param phoneNumber The original phone number string
/// @return List of possible phone number formats to try
List<String> normalizePhoneNumber(String phoneNumber) {
  // Clean the input first - remove any whitespace, hyphens, or other separators
  final String cleanedNumber = phoneNumber
      .trim()
      .replaceAll(' ', '')
      .replaceAll('-', '')
      .replaceAll('(', '')
      .replaceAll(')', '')
      .replaceAll('+', '');

  // Basic formats - all without spaces
  final List<String> formats = [];

  // Add cleaned original format (no spaces)
  formats.add(cleanedNumber);

  // Handle Ugandan numbers in various formats
  // Get the core number without any prefixes
  String coreNumber;

  if (cleanedNumber.startsWith("256")) {
    coreNumber = cleanedNumber.substring(3);
  } else if (cleanedNumber.startsWith("0")) {
    coreNumber = cleanedNumber.substring(1);
  } else {
    coreNumber = cleanedNumber;
  }

  // Add all possible formats - no spaces
  formats.add("0$coreNumber"); // e.g. 0782033409
  formats.add("256$coreNumber"); // e.g. 256782033409
  formats.add("+256$coreNumber"); // e.g. +256782033409
  formats.add(coreNumber); // e.g. 782033409

  // Special case specifically for the number mentioned in the issue
  if (cleanedNumber == "0782033409" || coreNumber == "782033409") {
    if (kDebugMode) {
      print("🔧 Special case handling for number 0782033409 (no spaces)");
    }
  }

  if (kDebugMode) {
    print("📞 Normalized phone formats to try: $formats");
  }

  // Convert to Set and back to List to remove any duplicates
  return formats.toSet().toList();
}
