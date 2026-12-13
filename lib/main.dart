import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const MovieRecapApp());

class MovieRecapApp extends StatelessWidget {
  const MovieRecapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _movieController = TextEditingController();
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  // I RENDER URL DAHNA TUR:
  final String serverUrl = "https://onrender.com";

  bool _isLoading = false;
  String _script = "";
  String? _audioPath;
  bool _isPlaying = false;

  Future<void> _generateRecap() async {
    if (_movieController.text.trim().isEmpty) return;
    setState(() {
      _isLoading = true;
      _script = "";
      _audioPath = null;
    });

    try {
      final response = await http.post(
        Uri.parse("$serverUrl/generate-recap"),
        body: {
          "movie_name": _movieController.text.trim(),
          "language": "English",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final bytes = base64Decode(data["audio_base64"]);
        final dir = await getTemporaryDirectory();
        final file = File("${dir.path}/recap.mp3");
        await file.writeAsBytes(bytes);

        setState(() {
          _script = data["script"];
          _audioPath = file.path;
        });
      } else {
        setState(() => _script = "Server Error: ${response.statusCode}");
      }
    } catch (e) {
      setState(() => _script = "Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAudio() async {
    if (_audioPath == null) return;
    if (_isPlaying) {
      await _audioPlayer.pause();
      setState(() => _isPlaying = false);
    } else {
      await _audioPlayer.play(DeviceFileSource(_audioPath!));
      setState(() => _isPlaying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI Movie Recap"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _movieController,
              decoration: const InputDecoration(
                labelText: "Movie Hming Ziak Rawh (eg. Inception)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _generateRecap,
                icon: const Icon(Icons.movie_creation),
                label: Text(_isLoading ? "Siam Mek A Ni..." : "Recap Siam Rawh"),
              ),
            ),
            const SizedBox(height: 16),
            if (_isLoading) const CircularProgressIndicator(),
            if (_audioPath != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _toggleAudio,
                    icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                    label: Text(_isPlaying ? "Pause Voice" : "Play Voiceover"),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _script));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Script copy a ni!")),
                      );
                    },
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Text(_script, style: const TextStyle(fontSize: 16, height: 1.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
