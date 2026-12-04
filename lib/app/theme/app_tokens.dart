import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

// 4px base grid.
abstract final class AppSpacing {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;

  // Page-level workspace padding.
  static const double page = s24;

  // Compact cell padding for dense tables / key-value editors.
  static const double cell = s12;
}

// Corner radius. Disciplined 4-10px; no pills except `full`.
abstract final class AppRadius {
  static const double sm = 4;
  static const double base = 6; // buttons, inputs, badges, tabs, menu items
  static const double md = 8; // panels, code editors
  static const double lg = 10; // modals, command palette
  static const double full = 9999;

  static const rSm = BorderRadius.all(Radius.circular(sm));
  static const rBase = BorderRadius.all(Radius.circular(base));
  static const rMd = BorderRadius.all(Radius.circular(md));
  static const rLg = BorderRadius.all(Radius.circular(lg));
}

// Fixed shell dimensions.
abstract final class AppLayout {
  static const double sidebarWidth = 248;
  static const double headerHeight = 48;
  static const double controlHeight = 32;
  static const double iconButtonSize = 28;
}

// Motion: immediate and mechanical.
abstract final class AppMotion {
  static const stateChange = Duration(milliseconds: 100);
  static const surfaceEnter = Duration(milliseconds: 180);
  static const surfaceExit = Duration(milliseconds: 120);

  static const stateChangeCurve = Curves.easeOut;
  static const surfaceEnterCurve = Cubic(0.2, 0, 0, 1);
  static const surfaceExitCurve = Cubic(0.3, 0, 1, 1);
}
