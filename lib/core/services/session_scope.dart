import 'package:flutter/material.dart';
import '../models/clinical_models.dart';

class SessionScope extends InheritedNotifier<ClinicalSession> {
  const SessionScope({
    super.key,
    required ClinicalSession session,
    required super.child,
  }) : super(notifier: session);

  static ClinicalSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope not found in widget tree');
    return scope!.notifier!;
  }
}
