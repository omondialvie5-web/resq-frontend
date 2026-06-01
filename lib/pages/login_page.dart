import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'user_page.dart';
import 'responder_page.dart';
import 'inst_admin_page.dart';
import 'super_admin_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool isLoading = false;

  Future<void> login() async {
    setState(() => isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:3000/auth/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": _emailController.text, "password": _passwordController.text}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String token = data['token'];
        String role = data['user']['role'];
        String uid = data['user']['id'];
        String instId = data['user']['institutionId'] ?? "";

        Widget nextPage;
        if (role == 'SUPER_ADMIN') {
          nextPage = SuperAdminPage(token: token);
        } else if (role == 'INSTITUTION_ADMIN') {
          nextPage = InstAdminPage(token: token, userId: uid, institutionId: instId);
        } else if (role == 'RESPONDER') {
          nextPage = ResponderPage(token: token, userId: uid);
        } else {
          nextPage = UserPage(token: token, userId: uid);
        }

        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => nextPage));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Invalid Credentials")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Server Error")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("RESQ", style: TextStyle(color: Colors.red, fontSize: 50, fontWeight: FontWeight.bold)),
            SizedBox(height: 40),
            TextField(controller: _emailController, decoration: InputDecoration(labelText: "Email", border: OutlineInputBorder()), style: TextStyle(color: Colors.white)),
            SizedBox(height: 20),
            TextField(controller: _passwordController, decoration: InputDecoration(labelText: "Password", border: OutlineInputBorder()), obscureText: true, style: TextStyle(color: Colors.white)),
            SizedBox(height: 30),
            isLoading ? CircularProgressIndicator() : ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, minimumSize: Size(double.infinity, 50)),
              onPressed: login, child: Text("LOGIN", style: TextStyle(color: Colors.white, fontSize: 20)),
            ),
          ],
        ),
      ),
    );
  }
}
