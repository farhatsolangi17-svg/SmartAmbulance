import 'package:cloud_firestore/cloud_firestore.dart';

class EmergencyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================
  // GET PENDING EMERGENCIES
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getPendingEmergencies() {
    return _firestore
        .collection('emergencies')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ============================================================
  // GET SINGLE EMERGENCY
  // ============================================================

  Future<DocumentSnapshot<Map<String, dynamic>>> getEmergency(
    String emergencyId,
  ) async {
    return await _firestore.collection('emergencies').doc(emergencyId).get();
  }

  // ============================================================
  // ACCEPT / START EMERGENCY
  // ============================================================

  Future<void> startEmergency({
    required String emergencyId,
    required String driverId,
  }) async {
    await _firestore.collection('emergencies').doc(emergencyId).update({
      'status': 'Active',
      'driverId': driverId,
      'acceptedAt': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // COMPLETE / END EMERGENCY
  // ============================================================

  Future<void> completeEmergency({
    required String emergencyId,
    required String driverId,
  }) async {
    final DocumentReference<Map<String, dynamic>> emergencyRef = _firestore
        .collection('emergencies')
        .doc(emergencyId);

    final DocumentSnapshot<Map<String, dynamic>> snapshot = await emergencyRef
        .get();

    if (!snapshot.exists) {
      throw Exception('Emergency not found.');
    }

    final Map<String, dynamic> data = snapshot.data() ?? {};

    final String currentDriverId = data['driverId']?.toString() ?? '';

    // Make sure this emergency belongs to this driver.
    if (currentDriverId.isNotEmpty && currentDriverId != driverId) {
      throw Exception('This emergency is assigned to another driver.');
    }

    // IMPORTANT:
    // This function ONLY completes the emergency.
    // It does NOT logout the driver.
    await emergencyRef.update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // REJECT EMERGENCY
  // ============================================================

  Future<void> rejectEmergency({required String emergencyId}) async {
    await _firestore.collection('emergencies').doc(emergencyId).update({
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // CANCEL EMERGENCY
  // ============================================================

  Future<void> cancelEmergency({required String emergencyId}) async {
    await _firestore.collection('emergencies').doc(emergencyId).update({
      'status': 'cancelled',
      'cancelledAt': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // UPDATE DRIVER ID
  // ============================================================

  Future<void> assignDriver({
    required String emergencyId,
    required String driverId,
  }) async {
    await _firestore.collection('emergencies').doc(emergencyId).update({
      'driverId': driverId,
      'status': 'Active',
      'acceptedAt': FieldValue.serverTimestamp(),
    });
  }
}
