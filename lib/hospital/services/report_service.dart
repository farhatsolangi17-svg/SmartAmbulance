import 'package:cloud_firestore/cloud_firestore.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================
  // GET REPORT DATA
  // ============================================================

  Stream<ReportData> getReportData({DateTime? startDate, DateTime? endDate}) {
    Query<Map<String, dynamic>> query = _firestore.collection('emergencies');

    if (startDate != null) {
      query = query.where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
      );
    }

    if (endDate != null) {
      query = query.where(
        'createdAt',
        isLessThanOrEqualTo: Timestamp.fromDate(endDate),
      );
    }

    return query.snapshots().map((snapshot) {
      int total = 0;
      int active = 0;
      int completed = 0;
      int rejected = 0;

      final Map<String, int> typeCounts = {};

      final List<EmergencyReport> recentReports = [];

      for (final document in snapshot.docs) {
        final Map<String, dynamic> data = document.data();

        total++;

        final String status = _stringValue(data['status']);

        final String normalizedStatus = status.toLowerCase().trim();

        // ------------------------------------------------------
        // STATUS
        // ------------------------------------------------------

        if (normalizedStatus == 'active' || normalizedStatus == 'accepted') {
          active++;
        } else if (normalizedStatus == 'completed' ||
            normalizedStatus == 'complete') {
          completed++;
        } else if (normalizedStatus == 'rejected' ||
            normalizedStatus == 'cancelled' ||
            normalizedStatus == 'canceled') {
          rejected++;
        }

        // ------------------------------------------------------
        // EMERGENCY TYPE
        // ------------------------------------------------------

        String emergencyType = _stringValue(data['emergencyType']);

        if (emergencyType.trim().isEmpty) {
          emergencyType = 'Unknown Emergency';
        }

        typeCounts[emergencyType] = (typeCounts[emergencyType] ?? 0) + 1;

        // ------------------------------------------------------
        // RECENT REPORT
        // ------------------------------------------------------

        recentReports.add(EmergencyReport.fromMap(document.id, data));
      }

      // Newest reports first
      recentReports.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Only show latest 10
      final List<EmergencyReport> limitedReports = recentReports
          .take(10)
          .toList();

      return ReportData(
        total: total,
        active: active,
        completed: completed,
        rejected: rejected,
        typeCounts: typeCounts,
        recentReports: limitedReports,
      );
    });
  }

  // ============================================================
  // STRING HELPER
  // ============================================================

  static String _stringValue(dynamic value) {
    if (value == null) {
      return '';
    }

    return value.toString();
  }
}

// ====================================================================
// REPORT DATA
// ====================================================================

class ReportData {
  final int total;
  final int active;
  final int completed;
  final int rejected;

  final Map<String, int> typeCounts;

  final List<EmergencyReport> recentReports;

  const ReportData({
    required this.total,
    required this.active,
    required this.completed,
    required this.rejected,
    required this.typeCounts,
    required this.recentReports,
  });

  factory ReportData.empty() {
    return const ReportData(
      total: 0,
      active: 0,
      completed: 0,
      rejected: 0,
      typeCounts: {},
      recentReports: [],
    );
  }
}

// ====================================================================
// EMERGENCY REPORT
// ====================================================================

class EmergencyReport {
  final String id;
  final String patientName;
  final String emergencyType;
  final String status;
  final DateTime createdAt;

  const EmergencyReport({
    required this.id,
    required this.patientName,
    required this.emergencyType,
    required this.status,
    required this.createdAt,
  });

  factory EmergencyReport.fromMap(String id, Map<String, dynamic> data) {
    DateTime createdAt = DateTime.now();

    final dynamic timestamp = data['createdAt'];

    if (timestamp is Timestamp) {
      createdAt = timestamp.toDate();
    } else if (timestamp is DateTime) {
      createdAt = timestamp;
    }

    return EmergencyReport(
      id: id,
      patientName: _stringValue(data['patientName']),
      emergencyType: _stringValue(data['emergencyType']).isEmpty
          ? 'Medical Emergency'
          : _stringValue(data['emergencyType']),
      status: _stringValue(data['status']).isEmpty
          ? 'Unknown'
          : _stringValue(data['status']),
      createdAt: createdAt,
    );
  }

  String get dateText {
    final String day = createdAt.day.toString().padLeft(2, '0');

    final String month = createdAt.month.toString().padLeft(2, '0');

    final String hour = createdAt.hour.toString().padLeft(2, '0');

    final String minute = createdAt.minute.toString().padLeft(2, '0');

    return '$day/$month/${createdAt.year} '
        '$hour:$minute';
  }
}

// ====================================================================
// HELPER
// ====================================================================

String _stringValue(dynamic value) {
  if (value == null) {
    return '';
  }

  return value.toString();
}
