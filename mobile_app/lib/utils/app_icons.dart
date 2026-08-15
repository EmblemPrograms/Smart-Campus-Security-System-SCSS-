import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Central icon set for the app.
///
/// Preference order per the design guideline: use the iOS-style
/// [CupertinoIcons] (rounded outline) where a good equivalent exists, and fall
/// back to Material `_outlined` icons otherwise. Keeping every icon here means
/// the whole app restyles from one file.
abstract final class AppIcons {
  // ---- Auth / form fields ------------------------------------------------
  static const IconData email = CupertinoIcons.mail;
  static const IconData password = CupertinoIcons.lock;
  static const IconData eyeShow = CupertinoIcons.eye;
  static const IconData eyeHide = CupertinoIcons.eye_slash;
  static const IconData person = CupertinoIcons.person;
  static const IconData phone = CupertinoIcons.phone;
  static const IconData idNumber = CupertinoIcons.number;
  static const IconData info = CupertinoIcons.info;
  static const IconData role = Icons.badge_outlined; // no clean iOS equivalent
  static const IconData save = Icons.save_outlined; // no clean iOS equivalent

  // ---- Media -------------------------------------------------------------
  static const IconData camera = CupertinoIcons.camera;
  static const IconData gallery = CupertinoIcons.photo_on_rectangle;
  static const IconData video = CupertinoIcons.videocam;
  static const IconData imagePlaceholder = CupertinoIcons.photo;
  static const IconData attachment = CupertinoIcons.paperclip;

  // ---- Home actions ------------------------------------------------------
  static const IconData logout = CupertinoIcons.square_arrow_right;
  static const IconData reportIncident = CupertinoIcons.exclamationmark_bubble;
  static const IconData anonymous = CupertinoIcons.eye_slash;
  static const IconData myReports = CupertinoIcons.folder;
  static const IconData notifications = CupertinoIcons.bell;
  static const IconData notificationsOff = CupertinoIcons.bell_slash;
  static const IconData safetyTips = CupertinoIcons.lightbulb;
  static const IconData chevron = CupertinoIcons.chevron_right;

  // ---- Report form / detail ---------------------------------------------
  static const IconData success = CupertinoIcons.check_mark_circled;
  static const IconData category = CupertinoIcons.square_grid_2x2;
  static const IconData calendar = CupertinoIcons.calendar;
  static const IconData edit = CupertinoIcons.pencil;
  static const IconData send = CupertinoIcons.paperplane;
  static const IconData location = CupertinoIcons.location;
  static const IconData locationPin = CupertinoIcons.location_solid;
  static const IconData locationOff = CupertinoIcons.location_slash;
  static const IconData refresh = CupertinoIcons.refresh;
  static const IconData inbox = CupertinoIcons.tray;
  static const IconData aiSparkle = CupertinoIcons.sparkles;
  static const IconData aiBrain = Icons.psychology_outlined; // no iOS equivalent

  // ---- SOS ---------------------------------------------------------------
  static const IconData sos = Icons.sos; // special glyph, no iOS equivalent
  static const IconData check = CupertinoIcons.check_mark;

  // ---- Notification types ------------------------------------------------
  static const IconData notifReceived = CupertinoIcons.envelope_open;
  static const IconData notifInvestigating = CupertinoIcons.search;
  static const IconData notifAlert = CupertinoIcons.exclamationmark_triangle;
  static const IconData notifEmergency = CupertinoIcons.exclamationmark_octagon;
  static const IconData announcement = Icons.campaign_outlined; // no iOS eq.
}
