import 'package:flutter/material.dart';
import '../models/weekly_report_model.dart';
import '../services/report_service.dart';

class WeeklyReportProvider extends ChangeNotifier {
  final ReportService _reportService = ReportService();

  WeeklyReportModel? _currentWeekReport;
  WeeklyReportModel? _lastWeekReport;
  bool _isLoading = false;
  String? _errorMessage;

  WeeklyReportModel? get currentWeekReport =>
      _currentWeekReport;
  WeeklyReportModel? get lastWeekReport => _lastWeekReport;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadReports(String uid) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _reportService.generateWeeklyReport(
            uid: uid, currentWeek: true),
        _reportService.generateWeeklyReport(
            uid: uid, currentWeek: false),
      ]);

      _currentWeekReport =
          results[0] as WeeklyReportModel;
      _lastWeekReport = results[1] as WeeklyReportModel;
    } catch (e) {
      _errorMessage = 'Failed to generate report.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}