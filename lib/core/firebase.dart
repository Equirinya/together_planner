import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// The Firestore database and the sign-in the whole app uses. Plain variables
// only so the golden tests can put a fake database and a fake user in their
// place before building a page; the app never reassigns them.
FirebaseFirestore firestore = FirebaseFirestore.instance;
FirebaseAuth auth = FirebaseAuth.instance;
