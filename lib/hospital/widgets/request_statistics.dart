import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class RequestStatistics extends StatelessWidget {
  const RequestStatistics({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('emergencies').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(30),
            decoration: _boxDecoration(),
            child: const Center(
              child: CircularProgressIndicator(color: Colors.red),
            ),
          );
        }

        if (snapshot.hasError) {
          return _messageCard(
            'Unable to load request statistics.',
            Icons.error_outline,
            Colors.red,
          );
        }

        final requests = snapshot.data?.docs ?? [];

        int total = requests.length;
        int pending = 0;
        int accepted = 0;
        int completed = 0;
        int cancelled = 0;

        for (final request in requests) {
          final status = request.data()['status']?.toString().toLowerCase();

          switch (status) {
            case 'pending':
              pending++;
              break;

            case 'accepted':
              accepted++;
              break;

            case 'completed':
              completed++;
              break;

            case 'cancelled':
              cancelled++;
              break;
          }
        }

        final int active = pending + accepted;

        return LayoutBuilder(
          builder: (context, constraints) {
            final bool isVeryNarrow = constraints.maxWidth < 360;

            final double spacing = 12;

            final double cardWidth = isVeryNarrow
                ? constraints.maxWidth
                : (constraints.maxWidth - spacing) / 2;

            return Column(
              children: [
                Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _StatisticCard(
                        title: 'Total',
                        value: total.toString(),
                        icon: Icons.assignment,
                        color: Colors.blue,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _StatisticCard(
                        title: 'Active',
                        value: active.toString(),
                        icon: Icons.emergency,
                        color: Colors.orange,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _StatisticCard(
                        title: 'Completed',
                        value: completed.toString(),
                        icon: Icons.check_circle,
                        color: Colors.green,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _StatisticCard(
                        title: 'Cancelled',
                        value: cancelled.toString(),
                        icon: Icons.cancel,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: _boxDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Request Status',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 18),

                      _StatusRow(
                        label: 'Pending',
                        value: pending,
                        color: Colors.orange,
                      ),

                      const SizedBox(height: 12),

                      _StatusRow(
                        label: 'Accepted',
                        value: accepted,
                        color: Colors.blue,
                      ),

                      const SizedBox(height: 12),

                      _StatusRow(
                        label: 'Completed',
                        value: completed,
                        color: Colors.green,
                      ),

                      const SizedBox(height: 12),

                      _StatusRow(
                        label: 'Cancelled',
                        value: cancelled,
                        color: Colors.red,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade200),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  static Widget _messageCard(String message, IconData icon, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: _boxDecoration(),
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
}

class _StatisticCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatisticCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 23),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    height: 1.1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatusRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),

        const SizedBox(width: 10),

        Text(
          value.toString(),
          maxLines: 1,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
