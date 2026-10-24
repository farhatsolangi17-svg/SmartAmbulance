import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class LiveAmbulanceMap extends StatelessWidget {
  const LiveAmbulanceMap({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance.ref('driverLocations').onValue,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(color: Colors.red),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 40),
                  const SizedBox(height: 10),
                  const Text(
                    'Unable to load ambulance locations.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        }

        final DataSnapshot dataSnapshot =
            snapshot.data?.snapshot ??
            FirebaseDatabase.instance.ref('driverLocations').get()
                as DataSnapshot;

        final dynamic rawData = dataSnapshot.value;

        if (rawData == null ||
            rawData is! Map<dynamic, dynamic> ||
            rawData.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 50,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No active ambulance location',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Driver live location will appear here during an active emergency.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          );
        }

        final List<Map<String, dynamic>> activeDrivers = [];

        rawData.forEach((key, value) {
          if (value is Map<dynamic, dynamic>) {
            final Map<String, dynamic> driverData = {};

            value.forEach((dataKey, dataValue) {
              driverData[dataKey.toString()] = dataValue;
            });

            final bool isActive = driverData['isActive'] == true;

            if (isActive) {
              driverData['driverId'] =
                  driverData['driverId']?.toString() ?? key.toString();

              activeDrivers.add(driverData);
            }
          }
        });

        if (activeDrivers.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 50,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No active ambulance',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'No driver is currently sharing an active emergency location.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: activeDrivers.map((driver) {
            return _AmbulanceLocationCard(driverData: driver);
          }).toList(),
        );
      },
    );
  }
}

class _AmbulanceLocationCard extends StatelessWidget {
  final Map<String, dynamic> driverData;

  const _AmbulanceLocationCard({required this.driverData});

  double _getDouble(String key) {
    final dynamic value = driverData[key];

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _getString(String key) {
    return driverData[key]?.toString() ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final String driverId = _getString('driverId');
    final String emergencyId = _getString('emergencyId');

    final double latitude = _getDouble('latitude');
    final double longitude = _getDouble('longitude');
    final double accuracy = _getDouble('accuracy');
    final double speed = _getDouble('speed') * 3.6;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =========================
            // HEADER
            // =========================

            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.local_shipping,
                    color: Colors.red,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Ambulance',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Real-time driver location',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.circle, size: 9, color: Colors.green),
                      SizedBox(width: 5),
                      Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            const Divider(),

            const SizedBox(height: 14),

            // =========================
            // LOCATION
            // =========================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_on, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Current Location',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Latitude: ${latitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 14),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Longitude: ${longitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 14),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Accuracy: ${accuracy.toStringAsFixed(1)} m',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // =========================
            // DRIVER INFORMATION
            // =========================
            Row(
              children: [
                Expanded(
                  child: _InfoBox(
                    icon: Icons.person_outline,
                    title: 'Driver',
                    value: driverId.isEmpty ? 'Unknown' : driverId,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _InfoBox(
                    icon: Icons.speed,
                    title: 'Speed',
                    value: '${speed.toStringAsFixed(1)} km/h',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // =========================
            // EMERGENCY ID
            // =========================
            _InfoBox(
              icon: Icons.emergency,
              title: 'Emergency ID',
              value: emergencyId.isEmpty ? 'Not available' : emergencyId,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoBox({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.red),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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
