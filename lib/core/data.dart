import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Shared access to Firebase.
final auth = FirebaseAuth.instance;
final reports = FirebaseFirestore.instance.collection('reports');

void toast(BuildContext context, String message) => ScaffoldMessenger.of(context)
    .showSnackBar(SnackBar(content: Text(message)));
