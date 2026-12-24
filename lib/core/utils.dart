import "package:flutter/material.dart";

String formatPrice(num value) {
  final rounded = value.round();
  if ((value - rounded).abs() < 0.005) {
    return "Rs. ${_groupThousands(rounded.toString())}";
  }
  final parts = value.toStringAsFixed(2).split('.');
  return "Rs. ${_groupThousands(parts[0])}.${parts[1]}";
}

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String initialsFromName(String name) {
  final parts = name.trim().split(RegExp(r"\s+")).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return "U";
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
}

String friendlyFirebaseError(String code) {
  switch (code) {
    case "invalid-email":
      return "Please enter a valid email address.";
    case "user-disabled":
      return "This account has been disabled.";
    case "user-not-found":
      return "No account was found for this email.";
    case "wrong-password":
    case "invalid-credential":
      return "Incorrect email or password.";
    case "email-already-in-use":
      return "An account with this email already exists.";
    case "weak-password":
      return "Password is too weak. Use at least 6 characters.";
    case "network-request-failed":
      return "Network error. Please check your connection and try again.";
    case "permission-denied":
      return "You do not have permission to perform this action.";
    default:
      return "Something went wrong. Please try again.";
  }
}

void showAppSnackBar(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? const Color(0xFFD96C6C) : const Color(0xFF5FAE8A),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = "Confirm",
  String cancelLabel = "Cancel",
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(cancelLabel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirmLabel)),
      ],
    ),
  );
  return result ?? false;
}
