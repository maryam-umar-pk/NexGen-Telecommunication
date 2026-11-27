import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/network/error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('ErrorMapper Tests', () {
    test('Maps AuthException 401 / invalid credentials correctly', () {
      const error = AuthException('Invalid login credentials', statusCode: '401');
      final message = ErrorMapper.map(error);
      expect(message, contains('Invalid phone number or PIN'));
    });

    test('Maps AuthException 429 rate limit correctly', () {
      const error = AuthException('Rate limit exceeded', statusCode: '429');
      final message = ErrorMapper.map(error);
      expect(message, contains('Too many login attempts'));
    });

    test('Maps PostgrestException 409 / unique constraint correctly', () {
      const error = PostgrestException(
        message: 'duplicate key value violates unique constraint',
        code: '23505',
        details: 'Key already exists',
      );
      final message = ErrorMapper.map(error);
      expect(message, contains('This record already exists or has already been updated'));
    });

    test('Maps PostgrestException 403 / RLS violation correctly', () {
      const error = PostgrestException(
        message: 'Permission denied',
        code: '42501',
      );
      final message = ErrorMapper.map(error);
      expect(message, contains('Access denied'));
    });

    test('Maps PostgrestException 404 / PGRST116 not found correctly', () {
      const error = PostgrestException(
        message: 'Row not found',
        code: 'PGRST116',
      );
      final message = ErrorMapper.map(error);
      expect(message, contains('Requested item could not be found'));
    });

    test('Maps PostgrestException 422 / check constraint correctly', () {
      const error = PostgrestException(
        message: 'Check constraint violation',
        code: '23514',
      );
      final message = ErrorMapper.map(error);
      expect(message, contains('Invalid data provided'));
    });

    test('Maps StorageException correctly', () {
      const error = StorageException('File size too large');
      final message = ErrorMapper.map(error);
      expect(message, contains('File size exceeds the limit'));
    });

    test('Maps SocketException offline error correctly', () {
      const error = SocketException('Failed host lookup');
      final message = ErrorMapper.map(error);
      expect(message, contains('No internet connection'));
    });

    test('Maps TimeoutException correctly', () {
      final error = TimeoutException('Connection timed out');
      final message = ErrorMapper.map(error);
      expect(message, contains('Request timed out'));
    });

    test('Maps generic exception with fallback message', () {
      final error = Exception('Some unknown error');
      final message = ErrorMapper.map(error);
      expect(message, contains('An unexpected error occurred'));
    });
  });
}
