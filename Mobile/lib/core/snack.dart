import 'package:flutter/material.dart';

class Snack {
  static void show(BuildContext context, String msg, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  static void ok(BuildContext context, String msg) => show(context, msg);
  static void err(BuildContext context, String msg) => show(context, msg, isError: true);
}
