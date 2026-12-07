import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF1E3A8A);       // Deep road blue
  static const accent = Color(0xFFF59E0B);        // Amber (construction)
  static const bg = Color(0xFFF8FAFC);
  static const card = Colors.white;
  static const textDark = Color(0xFF0F172A);
  static const textMuted = Color(0xFF64748B);
  static const running = Color(0xFF2563EB);
  static const completed = Color(0xFF16A34A);
  static const hold = Color(0xFFF59E0B);
  static const cancelled = Color(0xFFDC2626);
}

class WorkTypes {
  static const list = ['Road', 'Side Wall', 'Side Road'];
}

class Materials {
  static const list = ['Tar', 'Concrete', 'Interlock'];
}

class Statuses {
  static const running = 'Running';
  static const completed = 'Completed';
  static const hold = 'Hold';
  static const cancelled = 'Cancelled';
  static const list = [running, completed, hold, cancelled];

  static Color colorFor(String s) {
    switch (s) {
      case completed: return AppColors.completed;
      case hold: return AppColors.hold;
      case cancelled: return AppColors.cancelled;
      default: return AppColors.running;
    }
  }
}