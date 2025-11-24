import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FocusProvider with ChangeNotifier {
  bool _isRunning = false;
  int _elapsedSeconds = 0;
  int _totalFocusSeconds = 0;
  Timer? _timer;

  bool get isRunning => _isRunning;
  int get elapsedSeconds => _elapsedSeconds;
  int get totalFocusSeconds => _totalFocusSeconds;

  String get formattedTime {
    final minutes = (_elapsedSeconds / 60).floor();
    final seconds = _elapsedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  String get formattedTotalTime {
    final hours = (_totalFocusSeconds / 3600).floor();
    final minutes = ((_totalFocusSeconds % 3600) / 60).floor();
    return '${hours}h ${minutes}m';
  }

  FocusProvider() {
    _loadTotalFocusTime();
  }

  Future<void> _loadTotalFocusTime() async {
    final prefs = await SharedPreferences.getInstance();
    _totalFocusSeconds = prefs.getInt('totalFocusSeconds') ?? 0;
    notifyListeners();
  }

  Future<void> _saveTotalFocusTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('totalFocusSeconds', _totalFocusSeconds);
  }

  void toggleTimer() {
    if (_isRunning) {
      _stopTimer();
    } else {
      _startTimer();
    }
  }

  void _startTimer() {
    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedSeconds++;
      _totalFocusSeconds++;
      if (_totalFocusSeconds % 10 == 0) {
        _saveTotalFocusTime(); // Save periodically
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void _stopTimer() {
    _isRunning = false;
    _timer?.cancel();
    _elapsedSeconds = 0; // Reset current session or keep it? User asked for "on and off", usually implies pause or stop. Let's reset session for now but keep total.
    _saveTotalFocusTime();
    notifyListeners();
  }
  
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Data backup/restore method
  Future<void> importTotalTime(int seconds) async {
    _totalFocusSeconds = seconds;
    await _saveTotalFocusTime();
    notifyListeners();
  }
}
