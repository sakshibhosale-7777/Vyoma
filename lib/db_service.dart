import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/material.dart';
// 🔴 CRITICAL: Using 'as fs' to prevent naming conflicts
import 'package:cloud_firestore/cloud_firestore.dart' as fs;

class DBService {
  // Use 'fs.' prefix here for Firestore classes
  final fs.FirebaseFirestore _db = fs.FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 1. Save User Profile
  Future<void> saveUserProfile(String name, String email, String? photoUrl) async {
    User? user = _auth.currentUser;
    if (user == null) return;

    await _db.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'last_login': fs.FieldValue.serverTimestamp(),
    }, fs.SetOptions(merge: true));
  }

  // 2. Add Contact (🔴 UPDATED: Throws Error if not logged in)
  Future<void> addContact(String name, String number) async {
    User? user = _auth.currentUser;
    
    // 🛑 Check: If no user is logged in, STOP and throw error
    if (user == null) {
      throw Exception("You are not logged in! Please Sign Out and Login again.");
    }

    await _db.collection('users').doc(user.uid).collection('contacts').add({
      'name': name,
      'number': number,
      'added_at': fs.FieldValue.serverTimestamp(),
    });
  }

  // 3. Delete Contact
  Future<void> deleteContact(String docId) async {
    User? user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('users').doc(user.uid).collection('contacts').doc(docId).delete();
  }

  // 4. Get Contacts Stream
  Stream<fs.QuerySnapshot> getContactsStream() {
    User? user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _db.collection('users').doc(user.uid).collection('contacts').orderBy('added_at').snapshots();
  }

  // 5. Get Contacts List
  Future<List<String>> getContactsList() async {
    User? user = _auth.currentUser;
    if (user == null) return [];

    fs.QuerySnapshot snapshot = await _db.collection('users').doc(user.uid).collection('contacts').get();
    return snapshot.docs.map((doc) => doc['number'] as String).toList();
  }

  // 6. Get Red Zones
  Future<List<Circle>> getRedZones() async {
    try {
      fs.QuerySnapshot snapshot = await _db.collection('red_zones').get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Circle(
          circleId: CircleId(doc.id),
          center: LatLng(data['lat'], data['lng']),
          radius: (data['radius'] as num).toDouble(),
          fillColor: Colors.red.withOpacity(0.4),
          strokeColor: Colors.red,
          strokeWidth: 2,
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // 7. Update User Settings (New Feature)
  Future<void> updateUserSetting(String key, dynamic value) async {
    User? user = _auth.currentUser;
    if (user == null) return;

    // Create a 'settings' map inside the user document
    await _db.collection('users').doc(user.uid).set({
      'settings': {
        key: value
      }
    }, fs.SetOptions(merge: true));
  }

  // 8. Send Password Reset Email (Forgot Password)
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // 9. Change Password (Logged In User)
  Future<void> changePassword(String newPassword) async {
    User? user = _auth.currentUser;
    if (user == null) throw Exception("No user found");
    
    // Updates the password in Firebase Auth
    await user.updatePassword(newPassword);
  }
}