import 'package:flutter/material.dart';

import '../services/report_service.dart';

class HospitalReportScreen extends StatefulWidget {
  const HospitalReportScreen({super.key});

  @override
  State<HospitalReportScreen> createState() => _HospitalReportScreenState();
}

class _HospitalReportScreenState extends State<HospitalReportScreen> {
  final ReportService _reportService = ReportService();

  String _selectedFilter = 'All Time';

  DateTime? _startDate;
  DateTime? _endDate;

  Future<void> _selectDateRange() async {
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: DateTime.now().subtract(const Duration(days: 30)),
        end: DateTime.now(),
      ),
    );

    if (range == null) return;

    setState(() {
      _selectedFilter = 'Custom Range';
      _startDate = range.start;
      _endDate = DateTime(
        range.end.year,
        range.end.month,
        range.end.day,
        23,
        59,
        59,
      );
    });
  }

  void _setFilter(String filter) {
    final DateTime now = DateTime.now();

    setState(() {
      _selectedFilter = filter;

      if (filter == 'Today') {
        _startDate = DateTime(now.year, now.month, now.day);

        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
      } else if (filter == 'This Week') {
        final int daysFromMonday = now.weekday - 1;

        final DateTime start = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: daysFromMonday));

        _startDate = start;

        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
      } else if (filter == 'This Month') {
        _startDate = DateTime(now.year, now.month, 1);

        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
      } else {
        _startDate = null;
        _endDate = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      appBar: AppBar(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Hospital Reports',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: StreamBuilder<ReportData>(
        stream: _reportService.getReportData(
          startDate: _startDate,
          endDate: _endDate,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.red),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load reports.\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          final ReportData report = snapshot.data ?? ReportData.empty();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =================================================
                // HEADER
                // =================================================

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.assessment,
                          color: Colors.red,
                          size: 30,
                        ),
                      ),
                      SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Emergency Reports',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Hospital emergency activity overview',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // =================================================
                // FILTER
                // =================================================
                const Text(
                  'Report Period',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _filterButton('All Time'),
                    _filterButton('Today'),
                    _filterButton('This Week'),
                    _filterButton('This Month'),
                    OutlinedButton.icon(
                      onPressed: _selectDateRange,
                      icon: const Icon(Icons.date_range, size: 18),
                      label: const Text('Custom Range'),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // =================================================
                // SUMMARY
                // =================================================
                const Text(
                  'Emergency Summary',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final bool wide = constraints.maxWidth >= 700;

                    final double cardWidth = wide
                        ? (constraints.maxWidth - 24) / 4
                        : (constraints.maxWidth - 12) / 2;

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _summaryCard(
                          width: cardWidth,
                          title: 'Total',
                          value: report.total.toString(),
                          icon: Icons.emergency,
                          iconColor: Colors.red,
                        ),
                        _summaryCard(
                          width: cardWidth,
                          title: 'Active',
                          value: report.active.toString(),
                          icon: Icons.local_hospital,
                          iconColor: Colors.orange,
                        ),
                        _summaryCard(
                          width: cardWidth,
                          title: 'Completed',
                          value: report.completed.toString(),
                          icon: Icons.check_circle,
                          iconColor: Colors.green,
                        ),
                        _summaryCard(
                          width: cardWidth,
                          title: 'Rejected',
                          value: report.rejected.toString(),
                          icon: Icons.cancel,
                          iconColor: Colors.grey,
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 30),

                // =================================================
                // EMERGENCY TYPES
                // =================================================
                const Text(
                  'Emergency Types',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                _buildEmergencyTypes(report),

                const SizedBox(height: 30),

                // =================================================
                // RECENT REPORTS
                // =================================================
                const Text(
                  'Recent Emergency Reports',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                if (report.recentReports.isEmpty)
                  _emptyReports()
                else
                  Column(
                    children: report.recentReports
                        .map((item) => _reportCard(item))
                        .toList(),
                  ),

                const SizedBox(height: 25),

                // =================================================
                // INFORMATION
                // =================================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Reports are generated from '
                          'emergency records stored in '
                          'Firebase Firestore.',
                          style: TextStyle(
                            color: Colors.blue.shade800,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // FILTER BUTTON
  // ============================================================

  Widget _filterButton(String text) {
    final bool selected = _selectedFilter == text;

    return ElevatedButton(
      onPressed: () => _setFilter(text),
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? Colors.red : Colors.white,
        foregroundColor: selected ? Colors.white : Colors.black87,
        elevation: 0,
        side: BorderSide(color: selected ? Colors.red : Colors.grey.shade300),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(text),
    );
  }

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _summaryCard({
    required double width,
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // EMERGENCY TYPES
  // ============================================================

  Widget _buildEmergencyTypes(ReportData report) {
    if (report.typeCounts.isEmpty) {
      return _emptyReports();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: report.typeCounts.entries
            .map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.key,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        entry.value.toString(),
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  // ============================================================
  // REPORT CARD
  // ============================================================

  Widget _reportCard(EmergencyReport item) {
    Color statusColor;

    switch (item.status.toLowerCase()) {
      case 'active':
        statusColor = Colors.orange;
        break;

      case 'completed':
        statusColor = Colors.green;
        break;

      case 'rejected':
      case 'cancelled':
        statusColor = Colors.grey;
        break;

      default:
        statusColor = Colors.red;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.local_hospital, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.patientName.isEmpty
                      ? 'Unknown Patient'
                      : item.patientName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.emergencyType,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  item.dateText,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              item.status,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY
  // ============================================================

  Widget _emptyReports() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(
            Icons.assessment_outlined,
            size: 45,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          Text(
            'No report data available',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
