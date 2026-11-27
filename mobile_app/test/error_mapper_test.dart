import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/network/error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('ErrorMapper Tests', () {
    test('Maps HTTP 400 / Bad Request', () {
      const error = PostgrestException(message: 'Bad Request 400');
      final result = ErrorMapper.map(error);
      expect(result, 'Bad Request 400');
    });

    test('Maps AuthException 401 / invalid credentials', () {
      const error = AuthException('Invalid login credentials', statusCode: '401');
      final result = ErrorMapper.map(error);
      expect(result, 'Invalid phone number or PIN. Please check and try again.');
    });

    test('Maps PostgrestException 403 / permission denied (42501)', () {
      const error = PostgrestException(message: 'permission denied for table', code: '42501');
      final result = ErrorMapper.map(error);
      expect(result, 'Access denied. You do not have permission to perform this action.');
    });

    test('Maps PostgrestException 404 / not found (PGRST116)', () {
      const error = PostgrestException(message: 'Results contain 0 rows', code: 'PGRST116');
      final result = ErrorMapper.map(error);
      expect(result, 'Requested item could not be found.');
    });

    test('Maps PostgrestException 409 / unique constraint / duplicate payment (23505)', () {
      const error = PostgrestException(message: 'duplicate key value violates unique constraint 409 duplicate payment', code: '23505');
      final result = ErrorMapper.map(error);
      expect(result, 'This record already exists or has already been updated.');
    });

    test('Maps PostgrestException 422 / check constraint (23514)', () {
      const error = PostgrestException(message: 'violates check constraint 422', code: '23514');
      final result = ErrorMapper.map(error);
      expect(result, 'Invalid data provided. Please check input values.');
    });

    test('Maps AuthException 429 / rate limit', () {
      const error = AuthException('Rate limit reached 429', statusCode: '429');
      final result = ErrorMapper.map(error);
      expect(result, 'Too many login attempts. Please wait a moment and try again.');
    });

    test('Maps PostgrestException 500 / Internal Server Error', () {
      const error = PostgrestException(message: 'Internal Server Error 500');
      final result = ErrorMapper.map(error);
      expect(result, 'Internal Server Error 500');
    });

    test('Maps SocketException (offline / network failure)', () {
      const error = SocketException('No internet connection');
      final result = ErrorMapper.map(error);
      expect(result, 'No internet connection. Check mobile data and try again.');
    });

    test('Maps ClientException network error', () {
      final error = Exception('ClientException: connection refused');
      final result = ErrorMapper.map(error);
      expect(result, 'No internet connection. Check mobile data and try again.');
    });

    test('Maps TimeoutException', () {
      final error = TimeoutException('Request timed out');
      final result = ErrorMapper.map(error);
      expect(result, 'Request timed out. Please check your connection and try again.');
    });

    test('Maps fallback / unknown exception without throwing', () {
      final error = Exception('Unknown random error');
      final result = ErrorMapper.map(error);
      expect(result, 'An unexpected error occurred. Please try again.');
    });
  });
}
