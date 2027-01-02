import 'package:clock/clock.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:intl/intl.dart';

/// Vrai si la caisse ouverte à [openedAt] l'a été avant [today] (minuit
/// local) : elle n'a pas été clôturée la veille.
bool isOpenedBeforeToday(DateTime openedAt, DateTime today) =>
    openedAt.toLocal().isBefore(today);

/// « depuis 14:29 » le jour même, « depuis hier 14:29 » la veille,
/// « depuis le 24 nov. 14:29 » avant. Sans la date, une caisse oubliée la
/// veille se lit comme ouverte dans la journée.
String sessionOpenedSinceLabel(DateTime openedAt, DateTime today) {
  final local = openedAt.toLocal();
  final time = DateFormat.Hm('fr_FR').format(local);
  if (!local.isBefore(today)) return 'depuis $time';
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  if (!local.isBefore(yesterday)) return 'depuis hier $time';
  return 'depuis le ${DateFormat('d MMM', 'fr_FR').format(local)} $time';
}

/// « aujourd'hui à 19:30 », « hier à 19:30 » ou « le 3 novembre à 19:30 ».
String closureLabel(DateTime closedAt, {DateTime? now}) {
  final local = closedAt.toLocal();
  final today = now ?? clock.now();
  final day = DateTime(local.year, local.month, local.day);
  final days = DateTime(
    today.year,
    today.month,
    today.day,
  ).difference(day).inDays;
  final time = DateFormat.Hm('fr_FR').format(local);
  return switch (days) {
    0 => 'aujourd’hui à $time',
    1 => 'hier à $time',
    _ => 'le ${DateFormat('d MMMM', 'fr_FR').format(local)} à $time',
  };
}

/// « Vendredi 25 décembre » : jour d'une session.
String sessionDayLabel(DateTime openedAt) => toBeginningOfSentenceCase(
  DateFormat('EEEE d MMMM', 'fr_FR').format(openedAt.toLocal()),
  'fr_FR',
);

/// « 08:05 à 19:12 », ou « 08:05 au 26 déc. 07:40 » si la caisse est restée
/// ouverte la nuit.
String sessionHoursLabel(DateTime openedAt, DateTime closedAt) {
  final opened = openedAt.toLocal();
  final closed = closedAt.toLocal();
  final time = DateFormat.Hm('fr_FR');
  final isSameDay = DateUtils.isSameDay(opened, closed);
  return isSameDay
      ? '${time.format(opened)} à ${time.format(closed)}'
      : '${time.format(opened)} au '
            '${DateFormat('d MMM', 'fr_FR').format(closed)} '
            '${time.format(closed)}';
}
