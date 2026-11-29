import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorMapper {
  static String map(Object error) {
    final raw = error.toString();
    final lower = raw.toLowerCase();

    // 1. Check network & timeout errors FIRST (before AuthException / PostgrestException)
    if (error is SocketException ||
        error is AuthRetryableFetchException ||
        lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset')) {
      return 'Make sure your device is connected to the internet.';
    }

    if (error is TimeoutException || lower.contains('timed out')) {
      return 'Connection timed out. Please check your internet and try again.';
    }

    // 2. Authentication errors
    if (error is AuthException) {
      final status = int.tryParse(error.statusCode ?? '');
      final msgLower = error.message.toLowerCase();
      if (status == 401 || msgLower.contains('invalid login credentials')) {
        return 'Incorrect phone number or PIN. Please check your details and try again.';
      }
      if (status == 429 || msgLower.contains('rate limit')) {
        return 'Too many login attempts. Please wait a moment and try again.';
      }
      return 'Authentication failed. Please try again.';
    }

    // 3. Database (Postgrest) errors
    if (error is PostgrestException) {
      final code = error.code;
      final msgLower = error.message.toLowerCase();
      if (code == '23505' ||
          error.message.contains('409') ||
          msgLower.contains('duplicate key') ||
          msgLower.contains('already exists')) {
        return 'This record already exists or has already been updated.';
      }
      if (code == '42501' ||
          error.message.contains('403') ||
          msgLower.contains('permission denied')) {
        return 'Access denied. You do not have permission to perform this action.';
      }
      if (code == 'PGRST116' ||
          error.message.contains('404') ||
          msgLower.contains('not found')) {
        return 'Requested item could not be found.';
      }
      if (code == '23514' ||
          error.message.contains('422') ||
          msgLower.contains('violates check constraint')) {
        return 'Invalid data provided. Please check input values.';
      }
      if (code == '429' || error.message.contains('429')) {
        return 'Too many requests. Please try again later.';
      }
      return 'Something went wrong. Please try again in a moment.';
    }

    // 4. Storage upload errors
    if (error is StorageException) {
      if (error.message.toLowerCase().contains('size') ||
          error.message.toLowerCase().contains('large')) {
        return 'File size exceeds the limit. Please choose a smaller image (under 512 KB).';
      }
      return 'File upload failed. Please try again.';
    }

    return 'Something went wrong. Please try again in a moment.';
  }
}