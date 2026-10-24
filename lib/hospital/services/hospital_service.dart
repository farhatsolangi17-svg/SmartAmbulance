import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

class HospitalService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseDatabase _database = FirebaseDatabase.instance;

  // ============================================================
  // ACTIVE EMERGENCIES
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getActiveEmergencies() {
    return _firestore
        .collection('emergencies')
        .where('status', isEqualTo: 'Active')
        .snapshots();
  }

  // ============================================================
  // SINGLE EMERGENCY
  // ============================================================

  Stream<DocumentSnapshot<Map<String, dynamic>>> getEmergency(
    String emergencyId,
  ) {
    return _firestore.collection('emergencies').doc(emergencyId).snapshots();
  }

  // ============================================================
  // DRIVER LIVE LOCATION
  // ============================================================

  Stream<DocumentSnapshot<Map<String, dynamic>>> getDriverLocation(
    String driverId,
  ) {
    return _firestore.collection('drivers').doc(driverId).snapshots();
  }

  // ============================================================
  // ONLINE DRIVERS
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getOnlineDrivers() {
    return _firestore
        .collection('drivers')
        .where('isOnline', isEqualTo: true)
        .snapshots();
  }

  // ============================================================
  // PATIENT VITALS
  // ============================================================

  Stream<DatabaseEvent> getPatientVitals() {
    return _database.ref('patientVitals').onValue;
  }
}
