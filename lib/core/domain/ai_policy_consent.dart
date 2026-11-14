import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

bool isAiPolicyAccepted(SharedPreferences prefs) =>
    prefs.getBool(AppConstants.aiPolicyAcceptedKey) ?? false;

Future<void> markAiPolicyAccepted(SharedPreferences prefs) async {
  await prefs.setBool(AppConstants.aiPolicyAcceptedKey, true);
}
