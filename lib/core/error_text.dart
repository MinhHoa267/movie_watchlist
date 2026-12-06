import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';

/// Chuyen loi ky thuat thanh thong bao than thien cho nguoi dung.
String describeError(Object e) {
  if (e is DioException) {
    if (e.error is SocketException ||
        e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'Không có kết nối mạng. Vui lòng thử lại.';
    }
    if (e.response?.statusCode == 401) return 'API key TMDB không hợp lệ.';
    return 'Lỗi máy chủ (${e.response?.statusCode ?? '?'}).';
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') {
      return 'Không có quyền truy cập. Hãy kiểm tra Security Rules trên Firebase.';
    }
    return 'Lỗi Firebase (${e.code}).';
  }
  if (e is StateError) return e.message;
  return 'Đã có lỗi xảy ra. Vui lòng thử lại.';
}
