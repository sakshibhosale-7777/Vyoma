import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart'; // For kIsWeb checks
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vibration/vibration.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';


// Firebase Imports
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

// 🔴 CRITICAL FIX: Importing as 'fs' to avoid naming conflicts
import 'package:cloud_firestore/cloud_firestore.dart' as fs;

// 🔴 GLOBAL THEME CONTROLLER (Enables Dark Mode Switching)
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (Replace with your actual keys)
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyBJfX7ZdUeDbI4uR9aheRkezzaotR_MwSo",
      appId: "1:491433011108:web:777faa0b2c6f5a55110331",
      messagingSenderId: "491433011108",
      projectId: "sakshi-7821d",
      storageBucket: "sakshi-7821d.firebasestorage.app",
      authDomain: "sakshi-7821d.firebaseapp.com",
      measurementId: "G-NWQ7WL79YJ",
    ),
  );

  // 🔴 LOAD SAVED THEME PREFERENCE
  final prefs = await SharedPreferences.getInstance();
  final bool isDark = prefs.getBool('isDarkMode') ?? false;
  themeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;

  runApp(const WomenSafetyApp());
}

class WomenSafetyApp extends StatelessWidget {
  const WomenSafetyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 🔴 LISTEN TO THEME CHANGES
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) {
        return MaterialApp(
          title: 'Vyoma',
          debugShowCheckedModeBanner: false,
          themeMode: mode, // 👈 Uses the dynamic mode
          
          theme: ThemeData(
            primarySwatch: Colors.deepPurple,
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF3E5F5),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF4A148C),
              foregroundColor: Colors.white,
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style:ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A148C),
                foregroundColor: Colors.white,
              )
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF6A1B9A),
                side: const BorderSide(color: Color(0xFF6A1B9A)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Color(0xFFFF4081), // Light Pink Accent
              foregroundColor: Colors.white,
            ),
            
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF6A1B9A)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFFF4081), width: 2),
              ),
              prefixIconColor: const Color(0xFF6A1B9A),
            ),
          ),
          
          // ===================================================================
          // 🌙 DARK THEME (Dark Blue, Neon Accents)
          // ===================================================================
          darkTheme: ThemeData(
            primarySwatch: Colors.indigo,
            brightness: Brightness.dark,
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFF0D1117), // Deep Dark Blue
            primaryColor: const Color(0xFF304FFE), // Bright Blue
            
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF161B22), // Slightly lighter Dark Blue
              foregroundColor: Colors.white,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
            ),
            
            cardTheme: CardThemeData(
              color: const Color(0xFF161B22), // Dark Blue Card
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2979FF), // Bright Blue Button
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF2979FF),
                side: const BorderSide(color: Color(0xFF2979FF)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Color(0xFFEA80FC), // Neon Purple/Pink Accent
              foregroundColor: Colors.black,
            ),
            
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF21262D),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12), 
                borderSide: BorderSide.none
              ),
              prefixIconColor: const Color(0xFF8B949E),
            ),
          ),
          
          home: const SplashScreen(),
        );
      },
    );
  }
}
       

// =========================================================
// ☁️ DATABASE SERVICE (Backend Logic)
// =========================================================
class DBService {
  // 🔴 Using 'fs.' prefix for Firestore classes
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

  // 2. Add Contact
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

  // 4. Get Contacts Stream (For UI)
  Stream<fs.QuerySnapshot> getContactsStream() {
    User? user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _db.collection('users').doc(user.uid).collection('contacts').orderBy('added_at').snapshots();
  }

  // 5. Get Contacts List (For SMS)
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

  // 7. Update User Settings
  Future<void> updateUserSetting(String key, dynamic value) async {
    User? user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('users').doc(user.uid).set({
      'settings': {
        key: value
      }
    }, fs.SetOptions(merge: true));
  }

  // 🔴 8. Send Password Reset Email (IMPROVED with Error Handling)
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception("No account exists with this email address.");
      } else if (e.code == 'invalid-email') {
        throw Exception("The email address is invalid.");
      } else {
        throw Exception(e.message); // Other firebase errors
      }
    } catch (e) {
      throw Exception("Failed to send link: $e");
    }
  }

  // 🔴 9. Change Password (Logged In User)
  Future<void> changePassword(String newPassword) async {
    User? user = _auth.currentUser;
    if (user == null) throw Exception("No user found");
    await user.updatePassword(newPassword);
  }
}

// =========================================================
// 1️⃣ SPLASH SCREEN
// =========================================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  void _checkLogin() async {
    await Future.delayed(const Duration(seconds: 1));
    final prefs = await SharedPreferences.getInstance();
    bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => isLoggedIn ? const HomeDashboard() : const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color.fromARGB(255, 116, 66, 233),
      body: Center(child: Icon(Icons.shield, size: 100, color: Colors.white)),
    );
  }
}

// =========================================================
// 2️⃣ LOGIN SCREEN (With Strict Email Validation & Smart Popup)
// =========================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  File? _profileImage;
  bool _isLoading = false;
  final DBService _dbService = DBService();

  // 🔴 NEW: Helper function to validate email format
  bool _isValidEmail(String email) {
    final RegExp emailRegex = RegExp(r"^[a-zA-z0-9.]+@[a-zA-Z0-9]+\.[a-zA-Z]+");
    return emailRegex.hasMatch(email);
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    await showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        height: 150,
        color: Colors.white,
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.pink),
              title: const Text("Take a Photo"),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await picker.pickImage(source: ImageSource.camera);
                if (image != null) setState(() => _profileImage = File(image.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.image, color: Colors.blue),
              title: const Text("Choose from Gallery"),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                if (image != null) setState(() => _profileImage = File(image.path));
              },
            ),
          ],
        ),
      ),
    );
  }

  // 🔴 UPDATED: Login Logic with Validation
  void _loginUser() async {
    String name = _nameController.text.trim();
    String email = _emailController.text.trim();
    String password = _passController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ Fill all fields"), backgroundColor: Colors.red));
      return;
    }

    // 🔴 Validation Check
    if (!_isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ Invalid Email Format (e.g., name@gmail.com)"), backgroundColor: Colors.red));
      return;
    }
   

    setState(() => _isLoading = true);

    try {
      // 1. Authenticate
      UserCredential cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
      User? user = cred.user;

      if (user != null) {
        // 🔴 CHECK IF EMAIL IS VERIFIED
        if (!user.emailVerified) {
          await FirebaseAuth.instance.signOut(); // Kick them out
          if (mounted) {
            _showVerificationDialog(email, user);
          }
          return; // Stop here
        }

        // 2. Success Logic
        await _dbService.saveUserProfile("User", email, _profileImage?.path); 
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userEmail', email);
        
        if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeDashboard()));
      }

    } on FirebaseAuthException catch (e) {
      String error = "Login Failed";
      if (e.code == 'user-not-found') error = "No user found for that email.";
      else if (e.code == 'wrong-password') error = "Wrong password.";
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("❌ $error"), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  // 🔴 Dialog to force verification
  void _showVerificationDialog(String email, User? user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Verify Email"),
        content: Text("Your email $email is not verified yet. Check your inbox."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx), 
            child: const Text("OK")
          ),
          ElevatedButton(
            onPressed: () async {
              await user?.sendEmailVerification();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Link Resent! Check Spam."), backgroundColor: Colors.green));
            },
            child: const Text("Resend Link"),
          )
        ],
      ),
    );
  }
  // 🟢 REGISTER FUNCTION
  void _registerUser() async {
    String name = _nameController.text.trim();
    String email = _emailController.text.trim();
    String password = _passController.text.trim();
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ Please fill ALL fields to Register"), backgroundColor: Colors.orange));
      return;
    }
    if (!_isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ Invalid Email Format"), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Create New User
      UserCredential cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
      
      // 2. Send Verification Email
      if (cred.user != null) {
        await cred.user!.sendEmailVerification();
        
        // 3. Save Profile
        await _dbService.saveUserProfile(name, email, _profileImage?.path);
        
        // 4. Force Logout (Require Verification)
        await FirebaseAuth.instance.signOut();

        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text("Verification Sent!"),
              content: const Text("A verification link has been sent to your email. Please click it before logging in."),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx), 
                  child: const Text("OK")
                )
              ],
            ),
          );
        }
      }

    } on FirebaseAuthException catch (e) {
      String error = "Registration Failed";
      if (e.code == 'email-already-in-use') error = "Email is already registered. Please Login.";
      else if (e.code == 'weak-password') error = "Password is too weak (min 6 chars).";
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("❌ $error"), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

    

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        clientId: kIsWeb ? "YOUR_WEB_CLIENT_ID.apps.googleusercontent.com" : null, 
      );
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser != null) {
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        
        await FirebaseAuth.instance.signInWithCredential(credential);

        await _dbService.saveUserProfile(
           googleUser.displayName ?? "User", 
           googleUser.email, 
           googleUser.photoUrl
        );

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userEmail', googleUser.email);
        await prefs.setString('userName', googleUser.displayName ?? "User");
        if (googleUser.photoUrl != null) {
          await prefs.setString('profilePic', googleUser.photoUrl!);
        }

        if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeDashboard()));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Login Failed: $e"), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  // 🔴 UPDATED: Smart Forgot Password Popup
  void _forgotPassword() {
    final emailController = TextEditingController();
    bool isSending = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder( // Allows updating UI inside the dialog
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.lock_reset, color: Colors.pink),
                  SizedBox(width: 10),
                  Text("Reset Password"),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Enter your registered email. We will send you a secure link to set a new password.",
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: "Email Address",
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (isSending) 
                    const Center(child: CircularProgressIndicator())
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context), // Close Dialog
                  child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: isSending ? null : () async {
                    String email = emailController.text.trim();

                    // 1. Validate Empty
                    if (email.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter your email"), backgroundColor: Colors.orange));
                      return;
                    }

                    // 2. Validate Format
                    if (!_isValidEmail(email)) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ Invalid Email Format!"), backgroundColor: Colors.red));
                      return;
                    }

                    // 3. Start Sending
                    setDialogState(() => isSending = true); // Show spinner

                    try {
                      await _dbService.sendPasswordResetEmail(email);
                      
                      // Success!
                      if (mounted) {
                        Navigator.pop(context); // Close Popup
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("✅ Link Sent! Check your Inbox (and Spam)."), 
                            backgroundColor: Colors.green,
                            duration: Duration(seconds: 4),
                          ),
                        );
                      }
                    } catch (e) {
                      // Failure (User not found, etc.)
                      setDialogState(() => isSending = false); // Stop spinner
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll("Exception: ", "")), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text("Send Reset Link", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple.shade50, 
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Card(
                elevation: 8, 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(30.0), 
                  child: Column(
                    mainAxisSize: MainAxisSize.min, 
                    children: [
                      const Text("Your safety, one tap away", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.pink)),
                      const SizedBox(height: 30),

                      GestureDetector(
                        onTap: _pickImage,
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.pink.shade100,
                          backgroundImage: _profileImage != null ? FileImage(_profileImage!) : null,
                          child: _profileImage == null 
                              ? const Icon(Icons.add_a_photo, size: 40, color: Colors.pink) 
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text("Tap to set photo", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 30),
                      
                      if (_isLoading) const CircularProgressIndicator() else ...[
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(labelText: "Full Name", prefixIcon: Icon(Icons.person), border: OutlineInputBorder())
                        ),
                        const SizedBox(height: 15),
                        TextField(
                          controller: _emailController,
                          decoration: const InputDecoration(labelText: "Email", prefixIcon: Icon(Icons.email), border: OutlineInputBorder())
                        ),
                        const SizedBox(height: 15),
                        TextField(
                          controller: _passController,
                          obscureText: true, 
                          decoration: const InputDecoration(labelText: "Password", prefixIcon: Icon(Icons.lock), border: OutlineInputBorder())
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgotPassword,
                            child: const Text("Forgot Password?", style: TextStyle(color: Colors.pink, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(height: 5),
                        ElevatedButton(
                          onPressed: _loginUser, 
                          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50), backgroundColor: Colors.pink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          child: const Text("LOGIN", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _registerUser, 
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                            side: const BorderSide(color: Color(0xFF6A1B9A)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ),
                          child: const Text("REGISTER (New User)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF6A1B9A))),
                        ),
                        const Text("OR", style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          onPressed: _signInWithGoogle,
                          icon: const Icon(Icons.g_mobiledata, size: 30, color: Colors.red),
                          label: const Text("Sign in with Google"),
                          style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        ),
                      ]
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================
// 3️⃣ NAVIGATION DRAWER (With Settings)
// =========================================================
class SafetyDrawer extends StatefulWidget {
  const SafetyDrawer({super.key});

  @override
  State<SafetyDrawer> createState() => _SafetyDrawerState();
}

class _SafetyDrawerState extends State<SafetyDrawer> {
  String userName = "Guest";
  String userEmail = "";
  File? profileImage;

  @override
  void initState() {
    super.initState();
    _loadDrawerInfo();
  }

  Future<void> _loadDrawerInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString('userName') ?? "Guest";
      userEmail = prefs.getString('userEmail') ?? "";
      String? img = prefs.getString('profilePic');
      if (img != null && img.isNotEmpty && !img.startsWith('http')) {
        profileImage = File(img);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(userName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            accountEmail: Text(userEmail),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              backgroundImage: profileImage != null ? FileImage(profileImage!) : null,
              child: profileImage == null 
                  ? const Icon(Icons.person, color: Colors.pink, size: 40) 
                  : null,
            ),
            decoration: const BoxDecoration(color: Colors.pink),
          ),
          
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: const Text("My Account"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.contact_phone, color: Colors.pink),
            title: const Text("Emergency Contacts"),
            subtitle: const Text("Manage SOS numbers"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyContactsScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.local_police, color: Colors.blue),
            title: const Text("Helpline Numbers"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const HelplineScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text("Find Safe Route"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SafeRouteScreen()));
            },
          ),
          // 🔴 SETTINGS BUTTON
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text("Settings"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),

          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.exit_to_app, color: Colors.red),
            title: const Text("Sign Out", style: TextStyle(color: Colors.red)),
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              try {
                await GoogleSignIn().signOut();
                await FirebaseAuth.instance.signOut();
              } catch (e) {}
              
              if(context.mounted) {
                 Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
              }
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// =========================================================
// 4️⃣ DASHBOARD WITH DRAWER & MAP
// =========================================================
class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});
  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  final Set<Marker> _markers = {};
  
  @override
  void initState() {
    super.initState();
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    await Permission.location.request();
    Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('last_known_loc', "${position.latitude}, ${position.longitude}");

    setState(() {
      _currentPosition = position;
      _markers.add(
        Marker(
          markerId: const MarkerId('me'),
          position: LatLng(position.latitude, position.longitude),
          infoWindow: const InfoWindow(title: "I am here"),
        ),
      );
    });

    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(position.latitude, position.longitude), 15),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Vyoma"),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
      ),
      drawer: const SafetyDrawer(),
      body: Stack(
        children: [
          _currentPosition == null 
             ? const Center(child: CircularProgressIndicator()) 
             : GoogleMap(
                 initialCameraPosition: CameraPosition(
                   target: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                   zoom: 15,
                 ),
                 onMapCreated: (controller) => _mapController = controller,
                 markers: _markers,
                 myLocationEnabled: true,
               ),
          
          Positioned(
            bottom: 30, left: 0, right: 0,
            child: Center(
              child: GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SOSScreen(userLocation: _currentPosition))),
                child: Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.5), blurRadius: 15)]),
                  child: const Icon(Icons.sos, color: Colors.white, size: 40),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}

// =========================================================
// 5️⃣ SOS SCREEN WITH RED ZONES MAP
// =========================================================
class SOSScreen extends StatefulWidget {
  final Position? userLocation;
  const SOSScreen({super.key, this.userLocation});

  @override
  State<SOSScreen> createState() => _SOSScreenState();
}

class _SOSScreenState extends State<SOSScreen> {
  final DBService _db = DBService();
  final Set<Circle> _redZones = {
    Circle(circleId: const CircleId('danger1'), center: const LatLng(37.425, -122.085), radius: 500, fillColor: Colors.red.withOpacity(0.4), strokeColor: Colors.red, strokeWidth: 2),
  };

  @override
  void initState() {
    super.initState();
    _startEmergencyProtocol();
  }

  Future<void> _startEmergencyProtocol() async {
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(pattern: [500, 1000, 500, 1000]);
    }
    _sendEmergencySMS();
  }

  Future<void> _sendEmergencySMS() async {
    // ☁️ GET NUMBERS FROM CLOUD DB
    List<String> recipients = await _db.getContactsList();

    if (recipients.isEmpty) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ No contacts found in Database!"), backgroundColor: Colors.orange));
      return;
    }

    String googleMapsUrl;
    if (widget.userLocation != null) {
      googleMapsUrl = "http://googleusercontent.com/maps.google.com/?q=${widget.userLocation!.latitude},${widget.userLocation!.longitude}";
    } else {
      googleMapsUrl = "Location not available.";
    }
    String message = "🚨 HELP! I am in danger. Track me here: $googleMapsUrl";
    String recipientString = recipients.join(',');
    
    final Uri smsUri = Uri(
      scheme: 'sms',
      path: recipientString, 
      queryParameters: <String, String>{'body': message},
    ); 

    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("EMERGENCY MODE"), backgroundColor: Colors.red, foregroundColor: Colors.white),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            color: Colors.red[100],
            child: Row(
              children: [
                const Icon(Icons.warning, color: Colors.red, size: 30), 
                const SizedBox(width: 15), 
                Expanded(
                  child: Text(
                    "Alerting ${widget.userLocation == null ? '(Waiting for GPS...)' : 'contacts with your location!'}",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  )
                )
              ],
            ),
          ),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: widget.userLocation != null 
                    ? LatLng(widget.userLocation!.latitude, widget.userLocation!.longitude)
                    : const LatLng(37.427, -122.085), 
                zoom: 15
              ),
              circles: _redZones,
              myLocationEnabled: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context), 
                child: const Text("I AM SAFE (CANCEL)", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))
              ),
            ),
          )
        ],
      ),
    );
  }
}

// =========================================================
// 6️⃣ SAFE ROUTE SCREEN
// =========================================================
class SafeRouteScreen extends StatefulWidget {
  const SafeRouteScreen({super.key});

  @override
  State<SafeRouteScreen> createState() => _SafeRouteScreenState();
}

class _SafeRouteScreenState extends State<SafeRouteScreen> {
  final Set<Polyline> _polylines = {};
  final Set<Marker> _markers = {};
  
  final Set<Circle> _dangerZone = {
    Circle(
      circleId: const CircleId('bad_area'),
      center: const LatLng(37.424, -122.086), 
      radius: 200,
      fillColor: Colors.red.withOpacity(0.5),
      strokeColor: Colors.red,
      strokeWidth: 1,
    )
  };

  @override
  void initState() {
    super.initState();
    _createSafeRouteDemo();
  }

  void _createSafeRouteDemo() {
    LatLng start = const LatLng(37.42796133580664, -122.085749655962);
    LatLng end = const LatLng(37.422, -122.088);

    setState(() {
      _markers.add(Marker(markerId: const MarkerId('start'), position: start, infoWindow: const InfoWindow(title: "You")));
      _markers.add(Marker(markerId: const MarkerId('end'), position: end, icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue), infoWindow: const InfoWindow(title: "Destination")));

      _polylines.add(Polyline(
        polylineId: const PolylineId('unsafe'),
        points: [start, const LatLng(37.424, -122.086), end],
        color: Colors.red,
        width: 3,
        patterns: [PatternItem.dash(10), PatternItem.gap(10)],
      ));

      _polylines.add(Polyline(
        polylineId: const PolylineId('safe'),
        points: [
          start, 
          const LatLng(37.428, -122.09), 
          const LatLng(37.423, -122.092),
          end
        ],
        color: Colors.green,
        width: 5,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Safe Route Finder"), backgroundColor: Colors.green, foregroundColor: Colors.white),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.green[50],
            child: const Row(
              children: [
                Icon(Icons.directions_walk, color: Colors.green),
                SizedBox(width: 10),
                Expanded(child: Text("Green Line: Safe Route (Avoiding Crime Hotspots)")),
              ],
            ),
          ),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: LatLng(37.425, -122.088),
                zoom: 14.5,
              ),
              polylines: _polylines,
              circles: _dangerZone,
              markers: _markers,
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================
// 7️⃣ PROFILE SCREEN
// =========================================================
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _profileImage;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final DBService _dbService = DBService();
  
  String _lastLocation = "Loading...";
  List<String> _emergencyContacts = [];

  @override
  void initState() {
    super.initState();
    _loadAllProfileData();
  }

  Future<void> _loadAllProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameCtrl.text = prefs.getString('userName') ?? "User";
      _emailCtrl.text = prefs.getString('userEmail') ?? "";
      
      String? img = prefs.getString('profilePic');
      if (img != null && img.isNotEmpty) {
        if (!img.startsWith('http')) {
           _profileImage = File(img);
        }
      }
      _lastLocation = prefs.getString('last_known_loc') ?? "No location recorded yet";
      _emergencyContacts = prefs.getStringList('sos_contacts') ?? [];
    });
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profilePic', image.path);
      setState(() {
        _profileImage = File(image.path);
      });
    }
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', _nameCtrl.text);
    await prefs.setString('userEmail', _emailCtrl.text);
    
    // Save to Cloud as well
    await _dbService.saveUserProfile(_nameCtrl.text, _emailCtrl.text, _profileImage?.path);

    if(mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile Updated Successfully!"), backgroundColor: Colors.green));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Account"), backgroundColor: Colors.pink, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.pink.shade100,
                    backgroundImage: _profileImage != null ? FileImage(_profileImage!) : null,
                    child: _profileImage == null ? const Icon(Icons.person, size: 60, color: Colors.pink) : null,
                  ),
                  Positioned(
                    bottom: 0, 
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: const CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.camera_alt, color: Colors.pink, size: 20),
                      ),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 30),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Personal Information", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.pink)),
                    const SizedBox(height: 10),
                    TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: "Full Name", prefixIcon: Icon(Icons.person), border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: "Email", prefixIcon: Icon(Icons.email), border: OutlineInputBorder())),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
                        child: const Text("Update Info", style: TextStyle(color: Colors.white)),
                      ),
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.pin_drop, color: Colors.blue, size: 30),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Last Known Location", style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 5),
                          Text(_lastLocation, style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// 8️⃣ EMERGENCY CONTACTS SCREEN (Updated Stream Type)
// =========================================================
class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final DBService db = DBService(); 

    void showAddDialog() {
      final nameCtrl = TextEditingController();
      final numCtrl = TextEditingController();
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Add SOS Contact"),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Name", prefixIcon: Icon(Icons.person))),
            const SizedBox(height: 10),
            TextField(controller: numCtrl, decoration: const InputDecoration(labelText: "Phone Number", prefixIcon: Icon(Icons.phone)), keyboardType: TextInputType.phone),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                if (numCtrl.text.isNotEmpty) {
                  db.addContact(nameCtrl.text, numCtrl.text); // ☁️ Add to Cloud
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
              child: const Text("Save", style: TextStyle(color: Colors.white)),
            ),
          ],
        )
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Emergency Contacts"), backgroundColor: Colors.pink, foregroundColor: Colors.white),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        backgroundColor: Colors.pink,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      // ☁️ REAL-TIME DATA FROM CLOUD
      // 🔴 FIX: Using fs.QuerySnapshot here!
      body: StreamBuilder<fs.QuerySnapshot>(
        stream: db.getContactsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
             return const Center(child: Text("No contacts saved in Cloud.\nClick + to add.", textAlign: TextAlign.center));
          }

          var docs = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: docs.length,
            itemBuilder: (ctx, i) {
              var data = docs[i].data() as Map<String, dynamic>;
              return Card(
                elevation: 2,
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Colors.pinkAccent, child: Icon(Icons.person, color: Colors.white)),
                  title: Text(data['name'] ?? "Unknown", style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(data['number'] ?? ""),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => db.deleteContact(docs[i].id), // ☁️ Delete from Cloud
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// =========================================================
// 9️⃣ HELPLINE SCREEN
// =========================================================
class HelplineScreen extends StatelessWidget {
  const HelplineScreen({super.key});

  void _makeCall(BuildContext context, String number) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⚠️ Calling is not supported on Web. Please use a Phone."),
          backgroundColor: Colors.orange,
        ),
      );
    } else {
      final Uri launchUri = Uri(scheme: 'tel', path: number);
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not launch dialer")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> helplines = [
      {"title": "National Emergency Number", "number": "112", "icon": "🚨"},
      {"title": "Police", "number": "100", "icon": "👮‍♂️"},
      {"title": "Fire", "number": "101", "icon": "🚒"},
      {"title": "Ambulance", "number": "102", "icon": "🚑"},
      {"title": "Women Helpline", "number": "1091", "icon": "👩"},
      {"title": "Women Helpline (Domestic Abuse)", "number": "181", "icon": "🏠"},
      {"title": "Cyber Crime Helpline", "number": "1930", "icon": "💻"},
      {"title": "Child Helpline", "number": "1098", "icon": "👶"},
      {"title": "Road Accident", "number": "1073", "icon": "🚗"},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Emergency Helplines"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(10),
        itemCount: helplines.length,
        itemBuilder: (context, index) {
          final item = helplines[index];
          return Card(
            elevation: 3,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Text(
                item["icon"]!, 
                style: const TextStyle(fontSize: 30)
              ),
              title: Text(item["title"]!, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text("Dial: ${item['number']}", style: const TextStyle(color: Colors.blueGrey)),
              trailing: ElevatedButton.icon(
                onPressed: () => _makeCall(context, item['number']!),
                icon: const Icon(Icons.call, size: 18),
                label: const Text("Call"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// =========================================================
// 🔟 SETTINGS SCREEN (With Change Password)
// =========================================================
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final DBService _db = DBService();
  bool _isDarkMode = false;
  bool _isLocationOn = true;
  bool _areNotificationsOn = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
      _isLocationOn = prefs.getBool('isLocationOn') ?? true;
      _areNotificationsOn = prefs.getBool('areNotificationsOn') ?? true;
    });
  }

  // ... (Keep _toggleDarkMode, _toggleLocation, _toggleNotifications same as before) ...
  Future<void> _toggleDarkMode(bool value) async {
    setState(() => _isDarkMode = value);
    themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
    await _db.updateUserSetting('darkMode', value);
  }

  Future<void> _toggleLocation(bool value) async {
    setState(() => _isLocationOn = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLocationOn', value);
    await _db.updateUserSetting('shareLocation', value);
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _areNotificationsOn = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('areNotificationsOn', value);
    await _db.updateUserSetting('notifications', value);
  }

  // 🔴 NEW: Change Password Popup Logic
  void _showChangePasswordDialog() {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Change Password"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "New Password", prefixIcon: Icon(Icons.lock), border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Re-enter Password", prefixIcon: Icon(Icons.lock_outline), border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
            onPressed: () async {
              if (passCtrl.text != confirmCtrl.text) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Passwords do not match!"), backgroundColor: Colors.red));
                return;
              }
              if (passCtrl.text.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password must be 6+ chars"), backgroundColor: Colors.red));
                return;
              }

              try {
                // 1. Call Backend to Change Password
                await _db.changePassword(passCtrl.text);

                if (context.mounted) {
                  Navigator.pop(context); // Close dialog
                  
                  // 2. Show Success & Logout
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Password Changed! Logging out..."), backgroundColor: Colors.green));
                  
                  // 3. Clear Session & Redirect to Login
                  await FirebaseAuth.instance.signOut();
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.clear();

                  await Future.delayed(const Duration(seconds: 2)); // Wait for user to read message
                  
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
                  }
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e (Try logging in again first)"), backgroundColor: Colors.red));
              }
            },
            child: const Text("Update Password", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text("General", style: TextStyle(color: Colors.pink, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text("Dark Mode"),
                  subtitle: const Text("Reduce eye strain at night"),
                  secondary: const Icon(Icons.dark_mode),
                  value: _isDarkMode,
                  onChanged: _toggleDarkMode,
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text("Notifications"),
                  subtitle: const Text("Receive safety alerts"),
                  secondary: const Icon(Icons.notifications),
                  value: _areNotificationsOn,
                  onChanged: _toggleNotifications,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text("Privacy & Security", style: TextStyle(color: Colors.pink, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text("Share Live Location"),
                  subtitle: const Text("Allow contacts to see where you are"),
                  secondary: const Icon(Icons.location_on),
                  value: _isLocationOn,
                  onChanged: _toggleLocation,
                ),
                // 🔴 Updated List Tile
                ListTile(
                  leading: const Icon(Icons.security),
                  title: const Text("Change Password"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: _showChangePasswordDialog, // 👈 Calls the popup
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}