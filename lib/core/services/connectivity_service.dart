import 'package:connectivity_plus/connectivity_plus.dart';

/// Abstract interface for network connectivity monitoring
abstract class ConnectivityService {
  /// Check current network connectivity status
  Future<bool> isConnected();

  /// Stream of network connectivity changes
  Stream<bool> get onConnectivityChanged;
}

/// Implementation of connectivity service using connectivity_plus package
class ConnectivityServiceImpl implements ConnectivityService {
  final Connectivity connectivity;

  ConnectivityServiceImpl({Connectivity? connectivity})
    : connectivity = connectivity ?? Connectivity();

  @override
  Future<bool> isConnected() async {
    final result = await connectivity.checkConnectivity();
    return result.contains(ConnectivityResult.mobile) ||
        result.contains(ConnectivityResult.wifi) ||
        result.contains(ConnectivityResult.ethernet);
  }

  @override
  Stream<bool> get onConnectivityChanged {
    return connectivity.onConnectivityChanged.map((results) {
      return results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet);
    });
  }
}
