import 'package:flutter/painting.dart';

abstract final class AppColors {
  // Brand / semantic
  static const primaryAccent = Color(0xFFA78BFA);
  static const secondaryAccent = Color(0xFF67D5C5);
  static const success = Color(0xFF36C98F);
  static const warning = Color(0xFFF0B35A);
  static const errorStatus = Color(0xFFF16D78);

  // HTTP method colors (dark)
  static const methodGet = Color(0xFF67D5C5);
  static const methodPost = Color(0xFFA78BFA);
  static const methodPut = Color(0xFFF0B35A);
  static const methodPatch = Color(0xFF38BDF8);
  static const methodDelete = Color(0xFFF16D78);

  // Dark theme
  static const darkPrimary = Color(0xFFA78BFA);
  static const darkOnPrimary = Color(0xFF111318);
  static const darkPrimaryContainer = Color(0xFF2E254B);
  static const darkOnPrimaryContainer = Color(0xFFE8DDFF);
  static const darkSecondary = Color(0xFF67D5C5);
  static const darkOnSecondary = Color(0xFF111318);
  static const darkSurface = Color(0xFF111318);
  static const darkSurfaceSidebar = Color(0xFF171A21);
  static const darkSurfaceElevated = Color(0xFF1D222B);
  static const darkSurfaceInput = Color(0xFF151922);
  static const darkOnSurface = Color(0xFFF1F3F5);
  static const darkOnSurfaceMuted = Color(0xFF969EAA);
  static const darkBorder = Color(0xFF2B313C);
  static const darkBorderStrong = Color(0xFF3A4250);
  static const darkSecondaryContainer = Color(0xFF1B3B37);
  static const darkOnSecondaryContainer = Color(0xFFC7F2EB);
  static const darkErrorContainer = Color(0xFF4A1F25);
  static const darkOnErrorContainer = Color(0xFFFFD9DD);
  static const darkSurfaceHighest = Color(0xFF232A35);

  // Light theme
  static const lightPrimary = Color(0xFF674BB5);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightPrimaryContainer = Color(0xFFE8DDFF);
  static const lightOnPrimaryContainer = Color(0xFF21005E);
  static const lightSecondary = Color(0xFF006A60);
  static const lightOnSecondary = Color(0xFFFFFFFF);
  static const lightSurface = Color(0xFFF8F9FB);
  static const lightSurfaceSidebar = Color(0xFFF1F3F7);
  static const lightSurfaceElevated = Color(0xFFFFFFFF);
  static const lightSurfaceInput = Color(0xFFECEFF4);
  static const lightOnSurface = Color(0xFF171A21);
  static const lightOnSurfaceMuted = Color(0xFF5A6270);
  static const lightBorder = Color(0xFFDCE1EA);
  static const lightBorderStrong = Color(0xFFC4CBD8);
  static const lightSecondaryContainer = Color(0xFFCDEFEA);
  static const lightOnSecondaryContainer = Color(0xFF00201C);
  static const lightError = Color(0xFFC73A4E);
  static const lightErrorContainer = Color(0xFFFFDADD);
  static const lightOnErrorContainer = Color(0xFF410009);
  static const lightSuccess = Color(0xFF168A5C);
  static const lightWarning = Color(0xFF9A6700);
  static const lightMethodGet = Color(0xFF00796B);
  static const lightMethodPost = Color(0xFF674BB5);
  static const lightMethodPut = Color(0xFF9A6700);
  static const lightMethodPatch = Color(0xFF0369A1);
  static const lightMethodDelete = Color(0xFFC73A4E);
}
