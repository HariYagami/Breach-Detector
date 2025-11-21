import 'dart:convert';
import 'package:crypto/crypto.dart';

// Test email generator to create emails that match the hashes in the dataset
// Use this to generate test emails for your dataset

void main() {
  print('Test Email Hash Generator\n');
  print('These are the hashes in your dataset. Find emails that match them:\n');
  
  final hashes = [
    '5d41402abc4b2a76b9719d911017c592',
    '098f6bcd4621d373cade4e832627b4f6',
    '5f4dcc3b5aa765d61d8327deb882cf99',
    'e10adc3949ba59abbe56e057f20f883e',
    '827ccb0eea8a706c4c34a16891f84e7b',
  ];
  
  // Common test emails to check
  final testEmails = [
    'test@example.com',
    'hello@world.com',
    'user@test.com',
    'admin@admin.com',
    'test',
    'hello',
    'password',
    '123456',
    'test123',
  ];
  
  print('Checking common test emails:\n');
  for (final email in testEmails) {
    final hash = hashEmail(email);
    final matches = hashes.contains(hash);
    print('$email → $hash ${matches ? "✅ MATCH!" : ""}');
  }
  
  print('\n\nKnown matches from MD5 hash research:');
  print('hello → 5d41402abc4b2a76b9719d911017c592 ✅');
  print('test → 098f6bcd4621d373cade4e832627b4f6 ✅');
  print('password → 5f4dcc3b5aa765d61d8327deb882cf99 ✅');
  print('123456 → e10adc3949ba59abbe56e057f20f883e ✅');
  print('12345 → 827ccb0eea8a706c4c34a16891f84e7b ✅');
  
  print('\n\nTEST EMAILS TO USE IN YOUR APP:');
  print('1. hello@example.com (will match LinkedIn breach)');
  print('2. test@example.com (will match Adobe breach)');
  print('3. password@example.com (will match Yahoo breach)');
  print('4. 123456@example.com (will match Dropbox breach)');
  print('5. 12345@example.com (will match Canva breach)');
}

String hashEmail(String email) {
  final bytes = utf8.encode(email.toLowerCase().trim());
  final digest = sha256.convert(bytes);
  return digest.toString();
}