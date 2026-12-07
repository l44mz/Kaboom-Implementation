import 'package:dio/dio.dart';
import 'package:get/get.dart';

/// Turns any error from an API call into a short message for the user,
/// in the app's language (.tr). Messages written by the server stay as the server sent them.
String apiErrorMessage(Object error) {
  if (error is! DioException) {
    return 'Something went wrong. Please try again.'.tr;
  }

  final response = error.response;
  if (response == null) {
    return "Can't reach the server. Check your connection.".tr;
  }

  final data = response.data;
  switch (response.statusCode) {
    case 400:
      if (data is Map) {
        final fieldErrors = data['fieldErrors'];
        if (fieldErrors is List && fieldErrors.isNotEmpty) {
          final first = fieldErrors.first;
          if (first is Map && first['message'] != null) {
            return first['message'].toString();
          }
        }
        if (data['message'] != null) return data['message'].toString();
      }
      return 'Invalid input.'.tr;
    case 401:
      return 'Your session has ended. Please log in again.'.tr;
    case 403:
      return "You don't have permission to do that.".tr;
    case 404:
      return 'Not found.'.tr;
    case 409:
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      return 'This already exists.'.tr;
    default:
      return 'Something went wrong. Please try again.'.tr;
  }
}