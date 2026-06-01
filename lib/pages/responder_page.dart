import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ResponderPage extends StatefulWidget {
  final String token;
  final String userId;
  const ResponderPage({super.key, required this.token, required this.userId});

  @override
  State<ResponderPage> createState() => _ResponderPageState();
}

class _ResponderPageState extends State<ResponderPage> {
  late socket_io.Socket socket;
  late AudioPlayer audioPlayer;
  GoogleMapController? _mapController;
  
  bool isSirenActive = false;
  bool isArmed = false;
  String? currentEmergencyId;
  String lastAlert = "Siren Standby...";
  LatLng _currentMapPos = LatLng(0, 0);
  
  List<Map<String, String>> messages = [];
  final TextEditingController _msgController = TextEditingController();

  @override
  void initState() {
    super.initState();
    audioPlayer = AudioPlayer();
    connectSocket();
  }

  void connectSocket() {
    socket = socket_io.io('http://127.0.0.1:3000', {
      'transports': ['websocket'],
      'autoConnect': true,
    });

    socket.onConnect((_) {
      socket.emit('join-institution', '77603558-8ff6-4464-9727-b6ce7db7c87e');
    });

    socket.on('emergency-siren', (data) async {
      setState(() {
        isSirenActive = true;
        currentEmergencyId = data['emergencyId'];
        lastAlert = "🚨 ${data['description']}";
        _currentMapPos = LatLng(data['location']['lat'], data['location']['lng']);
      });

      // JOIN THE PRIVATE ROOM TO START CHATTING
      if (currentEmergencyId != null) {
        socket.emit('join-emergency', currentEmergencyId);
      }

      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_currentMapPos, 16));

      if (isArmed) {
        await audioPlayer.play(UrlSource('assets/sounds/siren.mp3'));
        await audioPlayer.setReleaseMode(ReleaseMode.loop);
      }
    });

    // LISTEN FOR CLAIM
    socket.on('emergency-claimed', (data) {
      if (data['emergencyId'] == currentEmergencyId) {
        setState(() {
          isSirenActive = false;
          lastAlert = "Emergency claimed by another responder.";
        });
        audioPlayer.stop();
      }
    });

    socket.on('receive-message', (data) {
      setState(() => messages.add({"sender": "User", "text": data['message']}));
    });
  }

  Future<void> claimEmergency() async {
    if (currentEmergencyId == null) {
      print("Error: No active emergency ID found");
      return;
    }

    print("Attempting to claim emergency: $currentEmergencyId");
    print("Using Token: ${widget.token}"); // Check if token is actually there

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:3000/emergency/claim'),
        headers: {
          "Content-Type": "application/json", 
          "Authorization": "Bearer ${widget.token}" // The Key
        },
        body: jsonEncode({"emergencyId": currentEmergencyId}),
      );

      print("Server Response: ${response.statusCode}");
      print("Response Body: ${response.body}");

      if (response.statusCode == 200) {
        setState(() {
          isSirenActive = false;
          lastAlert = "✅ YOU HAVE CLAIMED THIS TASK!";
        });
        audioPlayer.stop();
      } else {
        // This will tell us if it's a 401 (Auth error) or 400 (DB error)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Claim Failed: ${response.body}"))
        );
      }
    } catch (e) {
      print("Network Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Network Error")));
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
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _currentMapPos, zoom: 2),
            onMapCreated: (controller) => _mapController = controller,
            markers: {
              Marker(
                markerId: MarkerId("victim"),
                position: _currentMapPos,
                infoWindow: InfoWindow(title: "🚨 VICTIM LOCATION"),
              ),
            },
          ),
          if (isSirenActive)
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                color: Colors.red,
                padding: EdgeInsets.all(15),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.white),
                    SizedBox(width: 10),
                    Expanded(child: Text(lastAlert, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                      onPressed: claimEmergency, 
                      child: Text("CLAIM TASK"),
                    ),
                  ],
                ),
              ),
            ),
          if (currentEmergencyId != null)
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                height: 300,
                decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(15.0),
                      child: Text("Chat with Victim", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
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
            ),
          if (!isSirenActive)
            Positioned(
              bottom: 20, left: 20,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                onPressed: () async {
                  await audioPlayer.play(UrlSource('assets/sounds/siren.mp3'));
                  await audioPlayer.stop();
                  setState(() => isArmed = true);
                },
                child: Text(isArmed ? "✅ SIREN ARMED" : "🔓 ARM SIREN"),
              ),
            ),
        ],
      ),
    );
  }
}
