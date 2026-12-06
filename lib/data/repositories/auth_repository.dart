import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AppUser {
  const AppUser({required this.uid, this.name, this.email, this.photoUrl});
  final String uid;
  final String? name;
  final String? email;
  final String? photoUrl;
}

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  Future<bool> signInWithGoogle(); // false neu nguoi dung huy
  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn();
  final FirebaseAuth _auth;
  final GoogleSignIn _google;

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(uid: u.uid, name: u.displayName, email: u.email, photoUrl: u.photoURL);

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  Future<bool> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) return false;
    final tokens = await account.authentication;
    final cred = GoogleAuthProvider.credential(
        accessToken: tokens.accessToken, idToken: tokens.idToken);
    await _auth.signInWithCredential(cred);
    return true;
  }

  @override
  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }
}

/// Dung khi Firebase chua duoc cau hinh -> app van chay o che do khach.
class NoopAuthRepository implements AuthRepository {
  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);

  @override
  Future<bool> signInWithGoogle() =>
      throw StateError('Firebase chưa được cấu hình (chạy flutterfire configure).');

  @override
  Future<void> signOut() async {}
}
