import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'pages/login_page.dart';
import 'pages/user_page.dart';
import 'pages/responder_page.dart';
import 'pages/inst_admin_page.dart';
import 'pages/super_admin_page.dart';

void main() => runApp(const ResqApp());

class ResqApp extends StatelessWidget {
  const ResqApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, primarySwatch: Colors.red),
      home: const LoginPage(),
    );
  }
}
