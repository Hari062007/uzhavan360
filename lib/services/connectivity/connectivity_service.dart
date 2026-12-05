import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService._();

  static bool? mockInternetAvailable;

  static Future<bool> hasInternet() async {
    if (mockInternetAvailable != null) {
      return mockInternetAvailable!;
    }
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.contains(ConnectivityResult.none)) {
        return false;
      }
      final lookup = await InternetAddress.lookup('supabase.co')
          .timeout(const Duration(seconds: 3));
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
