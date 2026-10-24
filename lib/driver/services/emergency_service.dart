import 'package:cloud_firestore/cloud_firestore.dart';

class EmergencyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================
  // GET PENDING EMERGENCIES
  // ============================================================
  // All pending emergencies are visible to drivers.
  // Once an emergency becomes rejected/Active/completed,
  // it automatically disappears from this stream.

  Stream<QuerySnapshot<Map<String, dynamic>>> getPendingEmergencies(
    String driverId,
  ) {
    return _firestore
        .collection('emergencies')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // ============================================================
  // GET ACTIVE EMERGENCIES
  // ============================================================
  // Only the current driver's active emergency is returned.

  Stream<QuerySnapshot<Map<String, dynamic>>> getActiveEmergencies(
    String driverId,
  ) {
    return _firestore
        .collection('emergencies')
        .where('driverId', isEqualTo: driverId)
        .where('status', isEqualTo: 'Active')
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
    final emergencyRef = _firestore.collection('emergencies').doc(emergencyId);

    final driverRef = _firestore.collection('drivers').doc(driverId);

    await _firestore.runTransaction((transaction) async {
      final emergencySnapshot = await transaction.get(emergencyRef);

      final driverSnapshot = await transaction.get(driverRef);

      if (!emergencySnapshot.exists) {
        throw Exception('Emergency not found.');
      }

      if (!driverSnapshot.exists) {
        throw Exception('Driver profile not found.');
      }

      final emergencyData = emergencySnapshot.data() ?? {};

      final driverData = driverSnapshot.data() ?? {};

      final String emergencyStatus =
          emergencyData['status']?.toString().toLowerCase().trim() ?? '';

      final String assignedDriverId =
          emergencyData['driverId']?.toString().trim() ?? '';

      // Someone else already accepted this request.
      if (emergencyStatus != 'pending') {
        throw Exception(
          'This emergency has already been accepted by another driver.',
        );
      }

      if (assignedDriverId.isNotEmpty) {
        throw Exception('This emergency has already been assigned.');
      }

      // Check if this driver already has an active emergency.
      final String existingEmergencyId =
          driverData['assignedEmergencyId']?.toString().trim() ?? '';

      final String ambulanceStatus =
          driverData['ambulanceStatus']?.toString().trim() ?? 'Available';

      if (existingEmergencyId.isNotEmpty ||
          ambulanceStatus == 'On Route' ||
          ambulanceStatus == 'Busy') {
        throw Exception('You already have an active emergency.');
      }

      // ----------------------------------------------------------
      // EMERGENCY -> ACTIVE
      // ----------------------------------------------------------

      transaction.update(emergencyRef, {
        'status': 'Active',
        'driverId': driverId,
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      // ----------------------------------------------------------
      // DRIVER -> ON ROUTE
      // ----------------------------------------------------------

      transaction.set(driverRef, {
        'ambulanceStatus': 'On Route',
        'assignedEmergencyId': emergencyId,
        'lastAssignmentAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  // ============================================================
  // ACCEPT EMERGENCY
  // ============================================================

  Future<void> acceptEmergency({
    required String emergencyId,
    required String driverId,
  }) async {
    await startEmergency(emergencyId: emergencyId, driverId: driverId);
  }

  // ============================================================
  // COMPLETE EMERGENCY
  // ============================================================
  // Emergency remains ACTIVE until driver explicitly
  // presses End Emergency.

  Future<void> completeEmergency({
    required String emergencyId,
    required String driverId,
  }) async {
    final emergencyRef = _firestore.collection('emergencies').doc(emergencyId);

    final driverRef = _firestore.collection('drivers').doc(driverId);

    await _firestore.runTransaction((transaction) async {
      final emergencySnapshot = await transaction.get(emergencyRef);

      if (!emergencySnapshot.exists) {
        throw Exception('Emergency not found.');
      }

      final data = emergencySnapshot.data() ?? {};

      final String currentDriverId = data['driverId']?.toString().trim() ?? '';

      final String currentStatus =
          data['status']?.toString().toLowerCase().trim() ?? '';

      if (currentDriverId != driverId) {
        throw Exception('This emergency is assigned to another driver.');
      }

      if (currentStatus == 'completed') {
        return;
      }

      if (currentStatus != 'active') {
        throw Exception('Only an active emergency can be completed.');
      }

      // ----------------------------------------------------------
      // EMERGENCY -> COMPLETED
      // ----------------------------------------------------------

      transaction.update(emergencyRef, {
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });

      // ----------------------------------------------------------
      // DRIVER -> AVAILABLE
      // ----------------------------------------------------------

      transaction.set(driverRef, {
        'ambulanceStatus': 'Available',
        'assignedEmergencyId': FieldValue.delete(),
        'lastAssignmentAt': FieldValue.delete(),
      }, SetOptions(merge: true));
    });
  }

  // ============================================================
  // REJECT EMERGENCY
  // ============================================================
  // IMPORTANT:
  //
  // pending -> rejected
  //
  // The driver's ID is ALSO stored in driverId so that
  // Emergency History can find rejected emergencies.
  //
  // rejectedBy is also kept for clarity/auditing.

  Future<void> rejectEmergency({
    required String emergencyId,
    required String driverId,
  }) async {
    final emergencyRef = _firestore.collection('emergencies').doc(emergencyId);

    final driverRef = _firestore.collection('drivers').doc(driverId);

    await _firestore.runTransaction((transaction) async {
      final emergencySnapshot = await transaction.get(emergencyRef);

      final driverSnapshot = await transaction.get(driverRef);

      if (!emergencySnapshot.exists) {
        throw Exception('Emergency not found.');
      }

      final data = emergencySnapshot.data() ?? {};

      final String status =
          data['status']?.toString().toLowerCase().trim() ?? '';

      final String assignedDriverId = data['driverId']?.toString().trim() ?? '';

      // Emergency must still be pending.
      if (status != 'pending') {
        throw Exception('This emergency is no longer pending.');
      }

      // If emergency already has a driver assigned,
      // make sure it belongs to this driver.
      if (assignedDriverId.isNotEmpty && assignedDriverId != driverId) {
        throw Exception('This emergency is assigned to another driver.');
      }

      // ----------------------------------------------------------
      // EMERGENCY -> REJECTED
      // ----------------------------------------------------------
      //
      // IMPORTANT:
      // driverId is saved here so the History screen can find
      // this rejected emergency using:
      //
      // where('driverId', isEqualTo: currentDriver.uid)

      transaction.update(emergencyRef, {
        'status': 'rejected',

        // Driver who rejected this emergency.
        'driverId': driverId,

        // Keep rejectedBy as well.
        'rejectedBy': driverId,

        // Rejection timestamp.
        'rejectedAt': FieldValue.serverTimestamp(),
      });

      // ----------------------------------------------------------
      // DRIVER -> AVAILABLE
      // ----------------------------------------------------------
      //
      // Normally a pending emergency is not assigned to the
      // driver yet, but if an assignment exists, clear it safely.

      if (driverSnapshot.exists) {
        final driverData = driverSnapshot.data() ?? {};

        final String assignedEmergencyId =
            driverData['assignedEmergencyId']?.toString().trim() ?? '';

        if (assignedEmergencyId == emergencyId) {
          transaction.set(driverRef, {
            'ambulanceStatus': 'Available',
            'assignedEmergencyId': FieldValue.delete(),
            'lastAssignmentAt': FieldValue.delete(),
          }, SetOptions(merge: true));
        }
      }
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
  // ASSIGN DRIVER
  // ============================================================

  Future<void> assignDriver({
    required String emergencyId,
    required String driverId,
  }) async {
    await startEmergency(emergencyId: emergencyId, driverId: driverId);
  }

  // ============================================================
  // UPDATE AMBULANCE STATUS
  // ============================================================

  Future<void> updateAmbulanceStatus({
    required String driverId,
    required String status,
  }) async {
    await _firestore.collection('drivers').doc(driverId).set({
      'ambulanceStatus': status,
    }, SetOptions(merge: true));
  }
}
