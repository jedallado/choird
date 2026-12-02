import 'package:flutter/material.dart';

/// Formats a set's scheduled time as the clock time entered in the admin.
///
/// The API labels that value as UTC, but it is the service's wall-clock time,
/// not an instant that should move with the phone's timezone.
String formatScheduledFor(BuildContext context, DateTime scheduledFor) {
  final localizations = MaterialLocalizations.of(context);
  final wallClock = scheduledFor.toUtc();
  final date = localizations.formatMediumDate(wallClock);
  final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(wallClock));

  return '$date · $time';
}
