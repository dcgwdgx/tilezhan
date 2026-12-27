import 'package:hive_flutter/hive_flutter.dart';

// A new, name-bound key intentionally does not trust the legacy boolean:
// upgrades must obtain fresh affirmative consent before any score upload.
const leaderboardConsentKey = 'leaderboard_consent_name_v2';
bool _blockedForSession = false;

bool hasLeaderboardConsent(String name) {
  if (name.trim().isEmpty || _blockedForSession) return false;
  try {
    return Hive.box('prefs').get(leaderboardConsentKey) == name;
  } catch (_) {
    return false;
  }
}

Future<bool> allowLeaderboardSharing(String name) async {
  if (name.trim().isEmpty) return false;
  _blockedForSession = true;
  try {
    await Hive.box('prefs').put(leaderboardConsentKey, name);
    _blockedForSession = false;
    return hasLeaderboardConsent(name);
  } catch (_) {
    return false;
  }
}

/// Block immediately, including while persistence is pending. Do not claim
/// that previously published scores have been deleted.
Future<bool> stopLeaderboardSharing() async {
  _blockedForSession = true;
  try {
    await Hive.box('prefs').delete(leaderboardConsentKey);
    return !Hive.box('prefs').containsKey(leaderboardConsentKey);
  } catch (_) {
    return false;
  }
}
