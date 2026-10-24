import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';

class PatientService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  Future<String?> createEmergency() async {
    try {
      final User? user = _auth.currentUser;

      if (user == null) {
        return 'ERROR:Patient is not logged in.';
      }

      // ==========================================================
      // CHECK EXISTING ACTIVE EMERGENCY
      // ==========================================================

      final existing = await _firestore
          .collection('emergencies')
          .where('patientId', isEqualTo: user.uid)
          .where(
            'status',
            whereIn: [
              'pending',
              'Pending',
              'accepted',
              'Accepted',
              'Active',
              'active',
              'In Progress',
              'in progress',
            ],
          )
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        return 'ERROR:You already have an active emergency.';
      }

      // ==========================================================
      // CHECK LOCATION SERVICE
      // ==========================================================

      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        return 'ERROR:Please turn on your phone location.';
      }

      // ==========================================================
      // CHECK LOCATION PERMISSION
      // ==========================================================

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return 'ERROR:Location permission is required.';
      }

      if (permission == LocationPermission.deniedForever) {
        return 'ERROR:Location permission is permanently denied. '
            'Please enable it from settings.';
      }

      // ==========================================================
      // GET PATIENT LOCATION
      // ==========================================================

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final double patientLatitude = position.latitude;
      final double patientLongitude = position.longitude;

      // ==========================================================
      // GET PATIENT NAME
      // ==========================================================

      String patientName = 'Emergency Patient';

      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (userDoc.exists) {
        final data = userDoc.data();

        if (data != null &&
            data['name'] != null &&
            data['name'].toString().trim().isNotEmpty) {
          patientName = data['name'].toString().trim();
        }
      }

      // ==========================================================
      // CREATE FIRESTORE EMERGENCY
      // ==========================================================

      final emergencyRef = _firestore.collection('emergencies').doc();

      await emergencyRef.set({
        'patientId': user.uid,
        'patientName': patientName,
        'status': 'pending',

        'latitude': patientLatitude,
        'longitude': patientLongitude,

        'patientLatitude': patientLatitude,
        'patientLongitude': patientLongitude,

        'location':
            '${patientLatitude.toStringAsFixed(6)}, '
            '${patientLongitude.toStringAsFixed(6)}',

        'emergencyType': 'Medical Emergency',

        'driverId': '',

        'createdAt': FieldValue.serverTimestamp(),
      });

      // ==========================================================
      // CREATE PATIENT VITALS IN REALTIME DATABASE
      // ==========================================================

      final DatabaseReference vitalsRef = _database.ref(
        'patientVitals/${user.uid}',
      );

      await vitalsRef.set({
        'patientId': user.uid,
        'patientName': patientName,
        'emergencyId': emergencyRef.id,

        'temperature': null,
        'heartRate': null,
        'spo2': null,

        'lastUpdated': ServerValue.timestamp,
      });

      return 'SUCCESS:${emergencyRef.id}';
    } catch (e) {
      return 'ERROR:Failed to create emergency: $e';
    }
  }
}
