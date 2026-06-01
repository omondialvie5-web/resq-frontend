import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import 'package:geolocator/geolocator.dart';
import 'dart:convert';

class UserPage extends StatefulWidget {
  final String token;
  final String userId;
  const UserPage({super.key, required this.token, required this.userId});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  String aiAdvice = "Ready to help. Press SOS in case of emergency.";
  bool isLoading = false;
  String? currentEmergencyId;
  List<Map<String, String>> messages = [];
  final TextEditingController _msgController = TextEditingController();
  late socket_io.Socket socket;

  @override
  void initState() {
    super.initState();
    connectSocket();
  }

  void connectSocket() {
    socket = socket_io.io('http://127.0.0.1:3000', {
      'transports': ['websocket'],
      'autoConnect': true,
    });
    socket.connect();
    socket.on('receive-message', (data) {
      if (data['senderId'] != widget.userId) {
        setState(() => messages.add({"sender": "Responder", "text": data['message']}));
      }
    });
  }

  @override
  void dispose() {
    socket.dispose();
    super.dispose();
  }

  Future<void> triggerSOS() async {
    setState(() => isLoading = true);
    try {
      Position pos = await Geolocator.getCurrentPosition();
      final response = await http.post(
        Uri.parse('http://127.0.0.1:3000/sos/trigger'),
        headers: {"Content-Type": "application/json", "Authorization": "Bearer ${widget.token}"},
        body: jsonEncode({
          "description": "Medical Emergency",
          "latitude": pos.latitude,
          "longitude": pos.longitude,
          "institutionId": "77603558-8ff6-4464-9727-b6ce7db7c87e",
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        setState(() {
          aiAdvice = data['aiInstructions'];
          currentEmergencyId = data['emergency']['id'];
        });
        socket.emit('join-emergency', currentEmergencyId);
      }
    } catch (e) {
      setState(() => aiAdvice = "Connection Error. Check Server.");
    } finally {
      setState(() => isLoading = false);
    }
  }

  void sendMessage() {
    if (_msgController.text.isEmpty || currentEmergencyId == null) return;
    socket.emit('send-message', {
      "emergencyId": currentEmergencyId,
      "senderId": widget.userId,
      "message": _msgController.text,
      "institutionId": "77603558-8ff6-4464-9727-b6ce7db7c87e",
    });
    setState(() => messages.add({"sender": "Me", "text": _msgController.text}));
    _msgController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.red[900], borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
            child: Row(
              children: [
                CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.person, color: Colors.red)),
                SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Emergency Mode", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                    Text("Linked to City Hospital", style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                )
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: isLoading ? null : triggerSOS,
                    child: Container(
                      width: 200, height: 200,
                      decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.redAccent, blurRadius: 20, spreadRadius: 5)]
                      ),
                      child: Center(child: Text("SOS", style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold))),
                    ),
                  ),
                  SizedBox(height: 30),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Text(aiAdvice, style: TextStyle(color: Colors.white, fontSize: 18, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
          if (currentEmergencyId != null)
            Container(
              height: 300,
              decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Text("Live Chat with Responder", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.all(10),
                      itemCount: messages.length,
                      itemBuilder: (c, i) => Align(
                        alignment: messages[i]['sender'] == "Me" ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: EdgeInsets.symmetric(vertical: 5),
                          padding: EdgeInsets.all(10),
                          decoration: BoxDecoration(color: messages[i]['sender'] == "Me" ? Colors.red : Colors.grey[800], borderRadius: BorderRadius.circular(10)),
                          child: Text(messages[i]['text']!, style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Row(
                      children: [
                        Expanded(child: TextField(controller: _msgController, decoration: InputDecoration(hintText: "Type message...", fillColor: Colors.white10, filled: true, border: OutlineInputBorder()), style: TextStyle(color: Colors.white))),
                        SizedBox(width: 10),
                        IconButton(icon: Icon(Icons.send, color: Colors.red), onPressed: sendMessage),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
