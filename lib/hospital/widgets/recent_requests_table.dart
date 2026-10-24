import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class RecentRequestsTable extends StatelessWidget {
  const RecentRequestsTable({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('emergencies')
          .orderBy('createdAt', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: CircularProgressIndicator(color: Colors.red),
            ),
          );
        }

        if (snapshot.hasError) {
          return _messageCard(
            'Unable to load recent requests.',
            Icons.error_outline,
            Colors.red,
          );
        }

        final requests = snapshot.data?.docs ?? [];

        if (requests.isEmpty) {
          return _messageCard(
            'No emergency requests found.',
            Icons.inbox_outlined,
            Colors.grey,
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final bool isMobile = constraints.maxWidth < 600;

            // Keep the existing table design on wider screens.
            if (!isMobile) {
              return _buildTable(requests);
            }

            // On mobile, keep the table usable inside a contained
            // horizontal scroll area instead of allowing the whole
            // dashboard to overflow.
            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _buildDataTable(requests),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTable(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> requests,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _buildDataTable(requests),
        ),
      ),
    );
  }

  Widget _buildDataTable(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> requests,
  ) {
    return DataTable(
      headingRowColor: WidgetStatePropertyAll(Colors.grey.shade50),
      columnSpacing: 28,
      horizontalMargin: 16,
      columns: const [
        DataColumn(label: Text('Request ID')),
        DataColumn(label: Text('Patient')),
        DataColumn(label: Text('Location')),
        DataColumn(label: Text('Ambulance')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Time')),
      ],
      rows: requests.map((document) {
        final data = document.data();

        final String patientName = _stringValue(data['patientName']);

        final String location = _getLocation(data);

        final String driverId = _stringValue(data['driverId']);

        final String status = _stringValue(data['status']);

        final String time = _formatTimestamp(data['createdAt']);

        return DataRow(
          cells: [
            DataCell(
              Text(
                _shortId(document.id),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),

            DataCell(Text(patientName.isEmpty ? 'Unknown' : patientName)),

            DataCell(
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),

            DataCell(
              Text(driverId.isEmpty ? 'Not assigned' : _shortId(driverId)),
            ),

            DataCell(_StatusBadge(status: status.isEmpty ? 'Unknown' : status)),

            DataCell(Text(time)),
          ],
        );
      }).toList(),
    );
  }

  static Widget _messageCard(String message, IconData icon, Color color) {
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
          Icon(icon, size: 45, color: color),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  static String _stringValue(dynamic value) {
    if (value == null) {
      return '';
    }

    return value.toString();
  }

  static String _shortId(String value) {
    if (value.length <= 8) {
      return value;
    }

    return value.substring(0, 8);
  }

  static String _getLocation(Map<String, dynamic> data) {
    final dynamic location = data['location'];

    if (location != null && location.toString().trim().isNotEmpty) {
      return location.toString();
    }

    final dynamic latitude = data['latitude'];
    final dynamic longitude = data['longitude'];

    if (latitude != null && longitude != null) {
      return '$latitude, $longitude';
    }

    return 'Unavailable';
  }

  static String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) {
      return '--';
    }

    if (timestamp is Timestamp) {
      final DateTime dateTime = timestamp.toDate();

      final String hour = dateTime.hour.toString().padLeft(2, '0');

      final String minute = dateTime.minute.toString().padLeft(2, '0');

      return '${dateTime.day}/${dateTime.month} '
          '$hour:$minute';
    }

    return timestamp.toString();
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final String normalizedStatus = status.toLowerCase();

    Color color;

    if (normalizedStatus == 'accepted') {
      color = Colors.green;
    } else if (normalizedStatus == 'pending') {
      color = Colors.orange;
    } else if (normalizedStatus == 'completed') {
      color = Colors.blue;
    } else if (normalizedStatus == 'cancelled') {
      color = Colors.red;
    } else {
      color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
