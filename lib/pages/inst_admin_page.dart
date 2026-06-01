import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class InstAdminPage extends StatefulWidget {
  final String token;
  final String userId;
  final String institutionId;
  const InstAdminPage({super.key, required this.token, required this.userId, required this.institutionId});

  @override
  State<InstAdminPage> createState() => _InstAdminPageState();
}

class _InstAdminPageState extends State<InstAdminPage> {
  List responders = [];
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchResponders();
  }

  Future<void> fetchResponders() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:3000/admin/responders/${widget.institutionId}'),
        headers: {"Authorization": "Bearer ${widget.token}"},
      );
      if (res.statusCode == 200) setState(() => responders = jsonDecode(res.body));
    } catch (e) { print("Error: $e"); }
  }

  Future<void> addResponder() async {
    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:3000/admin/users'),
        headers: {"Content-Type": "application/json", "Authorization": "Bearer ${widget.token}"},
        body: jsonEncode({
          "fullName": _nameController.text,
          "email": _emailController.text,
          "password": _passController.text,
          "phone": _phoneController.text,
          "role": "RESPONDER",
          "institutionId": widget.institutionId,
        }),
      );
      if (res.statusCode == 201) {
        _nameController.clear(); _emailController.clear(); _passController.clear(); _phoneController.clear();
        fetchResponders();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Responder Added!")));
      }
    } catch (e) { print("Error: $e"); }
  }

  // --- SHIFT PICKER LOGIC ---
  Future<void> setShift(String rId, String rName) async {
    DateTime start = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime(2100)) ?? DateTime.now();
    TimeOfDay sTime = await showTimePicker(context: context, initialTime: TimeOfDay.now()) ?? TimeOfDay.now();
    
    DateTime end = await showDatePicker(context: context, firstDate: start, lastDate: DateTime(2100)) ?? start;
    TimeOfDay eTime = await showTimePicker(context: context, initialTime: TimeOfDay.now()) ?? TimeOfDay.now();

    DateTime finalStart = DateTime(start.year, start.month, start.day, sTime.hour, sTime.minute);
    DateTime finalEnd = DateTime(end.year, end.month, end.day, eTime.hour, eTime.minute);

    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:3000/admin/timetable'),
        headers: {"Content-Type": "application/json", "Authorization": "Bearer ${widget.token}"},
        body: jsonEncode({
          "responderId": rId,
          "institutionId": widget.institutionId,
          "shiftStart": finalStart.toIso8601String(),
          "shiftEnd": finalEnd.toIso8601String(),
        }),
      );
      if (res.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Shift set for $rName")));
      }
    } catch (e) { print("Shift Error: $e"); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text("Manage Institution"), backgroundColor: Colors.blueGrey[900]),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            color: Colors.grey[900],
            child: Column(
              children: [
                Text("Add New Responder", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                TextField(controller: _nameController, decoration: InputDecoration(labelText: "Full Name", fillColor: Colors.white10, filled: true), style: TextStyle(color: Colors.white)),
                TextField(controller: _emailController, decoration: InputDecoration(labelText: "Email", fillColor: Colors.white10, filled: true), style: TextStyle(color: Colors.white)),
                TextField(controller: _passController, decoration: InputDecoration(labelText: "Password", fillColor: Colors.white10, filled: true), obscureText: true, style: TextStyle(color: Colors.white)),
                TextField(controller: _phoneController, decoration: InputDecoration(labelText: "Phone", fillColor: Colors.white10, filled: true), style: TextStyle(color: Colors.white)),
                SizedBox(height: 10),
                ElevatedButton(onPressed: addResponder, child: Text("ADD RESPONDER"), style: ElevatedButton.styleFrom(backgroundColor: Colors.red)),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: responders.length,
              itemBuilder: (c, i) {
                var r = responders[i];
                return ListTile(
                  leading: CircleAvatar(child: Text(r['fullName'][0])),
                  title: Text(r['fullName'], style: TextStyle(color: Colors.white)),
                  subtitle: Text(r['email'], style: TextStyle(color: Colors.white70)),
                  trailing: ElevatedButton(
                    onPressed: () => setShift(r['id'], r['fullName']),
                    child: Text("SET SHIFT"),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
