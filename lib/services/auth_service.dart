
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // SIGNUP
  Future<UserCredential> signup({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();

    UserCredential credential =
    await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user!;

    try {
      await _firestore.runTransaction((transaction) async {
        final usernameRef = _firestore
            .collection('usernames')
            .doc(normalizedUsername);

        final usernameDoc = await transaction.get(usernameRef);

        if (usernameDoc.exists) {
          throw FirebaseAuthException(
            code: 'username-already-in-use',
            message: 'This username is already taken.',
          );
        }

        final userRef =
        _firestore.collection('users').doc(user.uid);

        // USERNAME RECORD
        transaction.set(usernameRef, {
          'uid': user.uid,
          'username': normalizedUsername,
          'email': normalizedEmail,
        });

        // USER PROFILE RECORD
        transaction.set(userRef, {
          'uid': user.uid,
          'fullName': name.trim(),
          'username': username.trim(),
          'usernameLower': normalizedUsername,
          'email': normalizedEmail,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      await user.updateDisplayName(name.trim());

      return credential;
    } catch (e) {
      try {
        await user.delete();
      } catch (_) {}

      rethrow;
    }
  }

  // LOGIN WITH EMAIL OR USERNAME
  Future<UserCredential> login({
    required String emailOrUsername,
    required String password,
  }) async {
    String loginValue = emailOrUsername.trim();

    // LOGIN USING USERNAME
    if (!loginValue.contains('@')) {
      final normalizedUsername = loginValue.toLowerCase();

      final usernameQuery = await _firestore
          .collection('usernames')
          .where(
        'username',
        isEqualTo: normalizedUsername,
      )
          .limit(1)
          .get();

      if (usernameQuery.docs.isEmpty) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Username not found.',
        );
      }

      final userData = usernameQuery.docs.first.data();

      final registeredEmail = userData['email'];

      if (registeredEmail == null ||
          registeredEmail.toString().trim().isEmpty) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Email not found for this username.',
        );
      }

      // GET REGISTERED EMAIL FROM USERNAMES COLLECTION
      loginValue = registeredEmail.toString().trim();
    }

    // FIREBASE EMAIL AND PASSWORD LOGIN
    return await _auth.signInWithEmailAndPassword(
      email: loginValue,
      password: password,
    );
  }

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
  }

  // FORGOT PASSWORD
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // CHANGE PASSWORD WITH RE-AUTHENTICATION
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No user is currently signed in.',
      );
    }

    final email = user.email;
    if (email == null || email.trim().isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-email',
        message: 'Unable to verify account email for password change.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email.trim(),
      password: currentPassword,
    );

    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  // LOAD USER PROFILE
  Future<Map<String, String>> loadUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      return {
        'name': 'NatureVerse User',
        'email': 'user@example.com',
        'profileImageBase64': '',
      };
    }

    String fullName = (user.displayName ?? '').trim();
    String email = (user.email ?? '').trim();
    String profileImageBase64 = '';

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data();
        final fsName = (data?['fullName'] ?? '').toString().trim();
        final fsEmail = (data?['email'] ?? '').toString().trim();
        final fsPhoto =
            (data?['profileImageBase64'] ?? '').toString().trim();
        if (fsName.isNotEmpty) fullName = fsName;
        if (fsEmail.isNotEmpty) email = fsEmail;
        if (fsPhoto.isNotEmpty) profileImageBase64 = fsPhoto;
      }
    } catch (_) {}

    return {
      'name': fullName.isNotEmpty ? fullName : 'NatureVerse User',
      'email': email.isNotEmpty ? email : 'user@example.com',
      'profileImageBase64': profileImageBase64,
    };
  }

  // UPDATE USER PROFILE NAME AND/OR PROFILE IMAGE (FIRESTORE BASE64 FOR CROSS-DEVICE SYNC)
  Future<void> updateUserProfile({
    String? fullName,
    String? profileImageBase64,
    bool clearProfileImage = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Please login to update your profile.',
      );
    }

    final updates = <String, dynamic>{
      'uid': user.uid,
      if ((user.email ?? '').trim().isNotEmpty) 'email': user.email!.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final trimmedName = fullName?.trim() ?? '';
    if (trimmedName.isNotEmpty) {
      await user.updateDisplayName(trimmedName);
      updates['fullName'] = trimmedName;
    }

    if (clearProfileImage) {
      updates['profileImageBase64'] = FieldValue.delete();
    } else if (profileImageBase64 != null &&
        profileImageBase64.trim().isNotEmpty) {
      updates['profileImageBase64'] = profileImageBase64.trim();
    }

    await _firestore.collection('users').doc(user.uid).set(
          updates,
          SetOptions(merge: true),
        );
  }
}
