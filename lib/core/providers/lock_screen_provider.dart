import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider managing the lock screen state and PIN authentication.
///
/// SECURITY DETAILS:
/// - PIN is stored as a SHA-256 hash, never in plaintext.
/// - Brute-force protection: 5 failed attempts → 30 second lockout.
/// - Default PIN on first launch: '000000' (user forced to change).
class LockScreenProvider extends ChangeNotifier {
  static const _pinHashKey = 'pin_hash';
  static const _pinSetupCompleteKey = 'pin_setup_complete';
  static const int pinLength = 6;
  static const int maxAttempts = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  bool _isLocked = true;
  bool _isSetupMode = false;
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;
  String _currentInput = '';
  String? _newPinFirstEntry; // For PIN change flow.
  String _errorMessage = '';

  bool get isLocked => _isLocked;
  bool get isSetupMode => _isSetupMode;
  int get failedAttempts => _failedAttempts;
  DateTime? get lockoutUntil => _lockoutUntil;
  String get currentInput => _currentInput;
  String get errorMessage => _errorMessage;
  bool get isLockedOut =>
      _lockoutUntil != null && DateTime.now().isBefore(_lockoutUntil!);
  int get inputLength => _currentInput.length;

  /// Remaining lockout seconds, 0 if not locked out.
  int get lockoutRemaining {
    if (_lockoutUntil == null) return 0;
    final remaining = _lockoutUntil!.difference(DateTime.now()).inSeconds;
    return remaining > 0 ? remaining : 0;
  }

  LockScreenProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final setupComplete = prefs.getBool(_pinSetupCompleteKey) ?? false;

    if (!setupComplete) {
      // First launch: set default PIN and enter setup mode.
      await _storePinHash(_hashPin('000000'));
      _isSetupMode = true;
    }

    _isLocked = true;
    notifyListeners();
  }

  // ─── PIN Input ──────────────────────────────────────────────────────────────

  /// Appends a digit to the current PIN input.
  void addDigit(String digit) {
    if (isLockedOut) return;
    if (_currentInput.length >= pinLength) return;

    _currentInput += digit;
    _errorMessage = '';
    notifyListeners();

    // Auto-submit when PIN length reached.
    if (_currentInput.length == pinLength) {
      _processInput();
    }
  }

  /// Removes the last digit from input.
  void removeDigit() {
    if (_currentInput.isEmpty) return;
    _currentInput = _currentInput.substring(0, _currentInput.length - 1);
    _errorMessage = '';
    notifyListeners();
  }

  /// Clears all input digits.
  void clearInput() {
    _currentInput = '';
    _errorMessage = '';
    notifyListeners();
  }

  // ─── PIN Processing ─────────────────────────────────────────────────────────

  Future<void> _processInput() async {
    if (_isSetupMode) {
      await _handleSetupInput();
    } else {
      await _handleUnlockInput();
    }
  }

  /// Handles PIN input during initial setup or PIN change.
  Future<void> _handleSetupInput() async {
    if (_newPinFirstEntry == null) {
      // First entry of new PIN.
      _newPinFirstEntry = _currentInput;
      _currentInput = '';
      _errorMessage = '';
      notifyListeners();
    } else {
      // Confirm entry.
      if (_currentInput == _newPinFirstEntry) {
        // PINs match — save and unlock.
        final hash = _hashPin(_currentInput);
        await _storePinHash(hash);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_pinSetupCompleteKey, true);

        _isSetupMode = false;
        _isLocked = false;
        _currentInput = '';
        _newPinFirstEntry = null;
        _errorMessage = '';
        _failedAttempts = 0;
      } else {
        // PINs don't match — restart.
        _newPinFirstEntry = null;
        _currentInput = '';
        _errorMessage = 'PIN\'ler eşleşmedi. Tekrar deneyin.';
      }
      notifyListeners();
    }
  }

  /// Handles PIN input for unlocking.
  Future<void> _handleUnlockInput() async {
    final inputHash = _hashPin(_currentInput);
    final storedHash = await _getStoredPinHash();

    if (inputHash == storedHash) {
      // Correct PIN.
      _isLocked = false;
      _failedAttempts = 0;
      _currentInput = '';
      _errorMessage = '';
      _lockoutUntil = null;
    } else {
      // Wrong PIN.
      _failedAttempts++;
      _currentInput = '';

      if (_failedAttempts >= maxAttempts) {
        _lockoutUntil = DateTime.now().add(lockoutDuration);
        _errorMessage = '${lockoutDuration.inSeconds}sn beklemeniz gerekiyor.';
        _failedAttempts = 0;

        // Auto-clear lockout after duration.
        Future.delayed(lockoutDuration, () {
          _lockoutUntil = null;
          _errorMessage = '';
          notifyListeners();
        });
      } else {
        final remaining = maxAttempts - _failedAttempts;
        _errorMessage = 'Yanlış PIN. $remaining deneme kaldı.';
      }
    }
    notifyListeners();
  }

  // ─── Lock / Unlock ──────────────────────────────────────────────────────────

  /// Locks the screen.
  void lock() {
    _isLocked = true;
    _currentInput = '';
    _errorMessage = '';
    notifyListeners();
  }

  /// Enters PIN change mode (from Settings).
  void startPinChange() {
    _isSetupMode = true;
    _newPinFirstEntry = null;
    _currentInput = '';
    _errorMessage = '';
    _isLocked = true;
    notifyListeners();
  }

  /// Returns the setup prompt text.
  String get setupPrompt {
    if (!_isSetupMode) return 'PIN girin';
    if (_newPinFirstEntry == null) return 'Yeni PIN belirleyin';
    return 'PIN\'i tekrar girin';
  }

  // ─── Crypto Helpers ─────────────────────────────────────────────────────────

  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }

  Future<void> _storePinHash(String hash) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinHashKey, hash);
  }

  Future<String?> _getStoredPinHash() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinHashKey);
  }
}
