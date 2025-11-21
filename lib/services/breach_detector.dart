import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:csv/csv.dart';

class BreachDetector {
  List<List<dynamic>> _breachData = [];
  bool _isDataLoaded = false;

  // Hash email using SHA-256
  String hashEmail(String email) {
    final bytes = utf8.encode(email.toLowerCase().trim());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Load breach data from CSV
  Future<void> loadBreachData() async {
    if (_isDataLoaded) return;

    try {
      final csvString = await rootBundle.loadString('assets/breaches_hashed.csv');
      final List<List<dynamic>> csvTable = const CsvToListConverter().convert(csvString);
      
      // Skip header row
      _breachData = csvTable.skip(1).toList();
      _isDataLoaded = true;
      
      print('✅ Loaded ${_breachData.length} breach records');
    } catch (e) {
      print('❌ Error loading breach data: $e');
      _breachData = [];
      _isDataLoaded = false;
    }
  }

  // Check for breaches by email
  Future<Map<String, dynamic>> checkForBreaches(String email) async {
    try {
      // Ensure data is loaded
      if (!_isDataLoaded) {
        await loadBreachData();
      }

      // Hash the email
      final emailHash = hashEmail(email);
      
      print('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('🔍 BREACH DETECTION PROCESS');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('Original Email: $email');
      print('Hashed Email: $emailHash');
      print('Searching in ${_breachData.length} breach records...');

      List<Map<String, dynamic>> matchingBreaches = [];

      // Search for matching hashes
      for (var row in _breachData) {
        if (row.isEmpty || row.length < 6) continue;

        String storedHash = row[0]?.toString().toLowerCase().trim() ?? '';
        
        // Direct hash match
        if (storedHash == emailHash) {
          print('🎯 MATCH FOUND: ${row[1]}');
          
          // Parse data types
          List<String> dataTypes = [];
          if (row[5] != null) {
            dataTypes = row[5].toString().split('|').map((e) => e.trim()).toList();
          }

          matchingBreaches.add({
            'name': row[1]?.toString() ?? 'Unknown Breach',
            'domain': email.split('@').last,
            'date': row[2]?.toString() ?? 'Unknown',
            'recordsLost': row[3]?.toString() ?? '0',
            'severity': row[4]?.toString() ?? 'Unknown',
            'dataTypes': dataTypes.isNotEmpty ? dataTypes : ['Email', 'Password'],
            'emailHash': storedHash,
          });
        }
      }

      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📊 RESULTS: ${matchingBreaches.length} breaches found');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

      return {
        'breaches': matchingBreaches,
        'totalBreaches': matchingBreaches.length,
        'status': matchingBreaches.isEmpty ? 'safe' : 'compromised',
        'emailHash': emailHash,
      };
    } catch (e) {
      print('❌ Error during breach check: $e');
      return {
        'breaches': [],
        'totalBreaches': 0,
        'status': 'error',
        'error': e.toString(),
      };
    }
  }

  // Check multiple emails at once
  Future<Map<String, Map<String, dynamic>>> checkMultipleEmails(List<String> emails) async {
    final results = <String, Map<String, dynamic>>{};
    
    for (final email in emails) {
      results[email] = await checkForBreaches(email);
    }
    
    return results;
  }

  // Get breach statistics
  Map<String, dynamic> getBreachStatistics() {
    if (!_isDataLoaded || _breachData.isEmpty) {
      return {
        'totalBreaches': 0,
        'totalRecords': 0,
        'highSeverity': 0,
        'mediumSeverity': 0,
        'lowSeverity': 0,
      };
    }

    int totalRecords = 0;
    int highSeverity = 0;
    int mediumSeverity = 0;
    int lowSeverity = 0;

    for (var row in _breachData) {
      if (row.length < 5) continue;

      // Count records
      try {
        final records = int.tryParse(row[3]?.toString().replaceAll(',', '') ?? '0') ?? 0;
        totalRecords += records;
      } catch (e) {
        // Skip invalid records
      }

      // Count severity
      final severity = row[4]?.toString() ?? '';
      if (severity == 'High') {
        highSeverity++;
      } else if (severity == 'Medium') {
        mediumSeverity++;
      } else if (severity == 'Low') {
        lowSeverity++;
      }
    }

    return {
      'totalBreaches': _breachData.length,
      'totalRecords': totalRecords,
      'highSeverity': highSeverity,
      'mediumSeverity': mediumSeverity,
      'lowSeverity': lowSeverity,
    };
  }

  // Test with sample emails (for testing purposes)
  Future<void> testWithSampleData() async {
    print('\n🧪 TESTING BREACH DETECTOR WITH SAMPLE DATA\n');
    
    final testEmails = [
      'test@example.com',      // SHA256: 973dfe463ec85785f5f95af5ba3906ee...
      'hello@world.com',       // Should not match
      'user@test.com',         // Should not match
    ];

    for (final email in testEmails) {
      final result = await checkForBreaches(email);
      print('Email: $email');
      print('Status: ${result['status']}');
      print('Breaches: ${result['totalBreaches']}');
      print('---');
    }
  }
}