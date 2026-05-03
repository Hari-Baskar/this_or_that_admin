import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign up with email and password
  Future<UserCredential> signUp(String email, String password, String name) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    if (credential.user != null) {
      await _updateAdminData(credential.user!, name);
    }
    
    return credential;
  }

  // Sign in with email and password
  Future<UserCredential> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    if (credential.user != null) {
      await _updateAdminData(credential.user!);
    }
    
    return credential;
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Update admin data in Firestore
  Future<void> _updateAdminData(User user, [String? name]) async {
    String? fcmToken;
    try {
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        fcmToken = await _messaging.getToken();
      }
    } catch (e) {
      print('Error getting FCM token: $e');
    }

    final adminData = {
      'uid': user.uid,
      'email': user.email,
      'fcmToken': fcmToken,
      'lastLogin': FieldValue.serverTimestamp(),
      'role': 'admin',
    };

    if (name != null) {
      adminData['name'] = name;
    }

    await _firestore.collection('admin').doc(user.uid).set(
      adminData,
      SetOptions(merge: true),
    );
  }
}
