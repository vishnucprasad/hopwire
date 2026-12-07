import 'package:flutter/material.dart';

/// An input with no fill, border or padding. For text that lives inside a
/// container that already provides its own chrome (table cells, code
/// editor). All state borders are cleared explicitly because the app-wide
/// InputDecorationTheme sets them.
InputDecoration bareInputDecoration({String? hintText, TextStyle? hintStyle}) {
  return InputDecoration(
    isDense: true,
    filled: false,
    hintText: hintText,
    hintStyle: hintStyle,
    contentPadding: EdgeInsets.zero,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
  );
}
