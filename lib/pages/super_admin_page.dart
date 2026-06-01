import 'package:flutter/material.dart';
import 'inst_admin_page.dart';

class SuperAdminPage extends StatelessWidget {
  final String token;
  const SuperAdminPage({super.key, required this.token});

  @override
  Widget build(BuildContext context) {
    // Mock data for institutions - in a real app, this comes from the backend
    final List<Map<String, String>> institutions = [
      {"name": "City Hospital", "id": "77603558-8ff6-4464-9727-b6ce7db7c87e"},
      {"name": "Metro Police", "id": "police-id-123"},
    ];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text("SUPER ADMIN"), backgroundColor: Colors.black),
      body: ListView(
        padding: EdgeInsets.all(20),
        children: [
          Text("Global Institutions", style: TextStyle(color: Colors.red, fontSize: 22)),
          SizedBox(height: 20),
          ...institutions.map((inst) => ListTile(
            title: Text(inst['name']!, style: TextStyle(color: Colors.white)),
            trailing: Icon(Icons.chevron_right, color: Colors.white),
            onTap: () {
              // NAVIGATE TO INSTITUTION ADMIN PAGE
              Navigator.push(context, MaterialPageRoute(
                builder: (context) => InstAdminPage(
                  token: token, 
                  userId: "super-admin", 
                  institutionId: inst['id']!
                )
              ));
            },
          )).toList(),
          SizedBox(height: 20),
          ElevatedButton(onPressed: () {}, child: Text("Create New Institution")),
        ],
      ),
    );
  }
}
