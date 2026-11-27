import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorMapper {
  static String map(Object error) {
    if (error is AuthException) {
      final status = int.tryParse(error.statusCode ?? '');
      if (status == 401 ||
          error.message.toLowerCase().contains('invalid login credentials')) {
        return 'Invalid phone number or PIN. Please check and try again.';
      }
      if (status == 429 || error.message.toLowerCase().contains('rate limit')) {
        return 'Too many login attempts. Please wait a moment and try again.';
      }
      if (error.message.isNotEmpty) {
        return error.message;
      }
      return 'Authentication failed. Please try again.';
    }

    if (error is PostgrestException) {
      final code = error.code;
      if (code == '23505' ||
          error.message.contains('409') ||
          error.message.toLowerCase().contains('duplicate key') ||
          error.message.toLowerCase().contains('already exists')) {
        return 'This record already exists or has already been updated.';
      }
      if (code == '42501' ||
          error.message.contains('403') ||
          error.message.toLowerCase().contains('permission denied')) {
        return 'Access denied. You do not have permission to perform this action.';
      }
      if (code == 'PGRST116' ||
          error.message.contains('404') ||
          error.message.toLowerCase().contains('not found')) {
        return 'Requested item could not be found.';
      }
      if (code == '23514' ||
          error.message.contains('422') ||
          error.message.toLowerCase().contains('violates check constraint')) {
        return 'Invalid data provided. Please check input values.';
      }
      if (code == '429' || error.message.contains('429')) {
        return 'Too many requests. Please try again later.';
      }
      if (error.message.isNotEmpty) {
        return error.message;
      }
      return 'Database error occurred. Please try again.';
    }

    if (error is StorageException) {
      if (error.message.toLowerCase().contains('size') ||
          error.message.toLowerCase().contains('large')) {
        return 'File size exceeds the limit. Please choose a smaller image (under 512 KB).';
      }
      if (error.message.isNotEmpty) {
        return error.message;
      }
      return 'File upload failed. Please try again.';
    }

    if (error is SocketException ||
        error.toString().contains('ClientException')) {
      return 'No internet connection. Check mobile data and try again.';
    }

    if (error is TimeoutException) {
      return 'Request timed out. Please check your connection and try again.';
    }

    final str = error.toString();
    if (str.contains('SocketException') ||
        str.contains('Network is unreachable') ||
        str.contains('Failed host lookup')) {
      return 'No internet connection. Check mobile data and try again.';
    }

    return 'An unexpected error occurred. Please try again.';
  }
}
