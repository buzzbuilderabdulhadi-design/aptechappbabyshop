import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFFF9F8F6);
  static const Color surface = Colors.white;
  static const Color primary = Color(0xFF8FB7B0);
  static const Color primaryDark = Color(0xFF6E9A93);
  static const Color accent = Color(0xFFF2D8D5);
  static const Color text = Color(0xFF2F3A3A);
  static const Color muted = Color(0xFF6F7C7C);
  static const Color border = Color(0xFFE7EAEA);
  static const Color danger = Color(0xFFD96C6C);
  static const Color success = Color(0xFF5FAE8A);
}

class AppConstants {
  static const String appName = 'BabyShopHub';
  static const String currencySymbol = 'Rs.';
  static const List<String> categories = [
    'Diapers',
    'Baby Food',
    'Baby Clothing',
    'Toys',
    'Other Baby Products',
  ];
  static const List<String> orderStatuses = [
    'Pending',
    'Confirmed',
    'Packed',
    'Shipped',
    'Out for Delivery',
    'Delivered',
    'Cancelled',
  ];
}
