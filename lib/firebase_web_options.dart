import 'package:firebase_core/firebase_core.dart';

/// Firebase settings for the web version. (Android and iOS read theirs from
/// google-services.json / GoogleService-Info.plist.) A web API key is public
/// by design; Firebase protects the project through its authorized domains.
const firebaseWebOptions = FirebaseOptions(
  apiKey: 'AIzaSyB6ddqF9Yg4Fr6hAHh5Ctvw4tLW5eX9u5A',
  appId: '1:246314210446:web:03069502b88a31184ba5df',
  messagingSenderId: '246314210446',
  projectId: 'asfoundationcom',
  authDomain: 'asfoundationcom.firebaseapp.com',
  storageBucket: 'asfoundationcom.firebasestorage.app',
  measurementId: 'G-BPCELG9H2Q',
);
