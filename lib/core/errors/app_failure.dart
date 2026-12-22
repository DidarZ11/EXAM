import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';

enum AppFailure {
  network,
  unavailable,
  denied,
  unexpected;

  static AppFailure from(Object error) => switch (error) {
    DioException(
      type: DioExceptionType.connectionError ||
          DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout,
    ) =>
      network,
    DioException(response: Response(statusCode: 401 || 403)) => denied,
    DioException(response: Response(statusCode: final int code))
        when code >= 500 =>
      unavailable,
    FirebaseException(code: 'network-request-failed') => network,
    FirebaseException(code: 'unavailable') => unavailable,
    FirebaseException(code: 'permission-denied') => denied,
    _ => unexpected,
  };
}
