
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'player_analysis_screen.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  PlatformFile? selectedVideo;

  bool isUploading = false;
  String message = '';

  Map<String, dynamic>? analysisResults;

  Future<void> pickVideo() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.video,
      );

      if (!mounted) return;

      if (file != null) {
        setState(() {
          selectedVideo = file;
          message = '';
          analysisResults = null;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Unable to select video: $e';
      });
    }
  }

  Future<void> uploadVideo() async {
    if (selectedVideo == null) {
      setState(() {
        message = 'Please select a video first.';
      });
      return;
    }

    final file = selectedVideo!;

    setState(() {
      isUploading = true;
      message = 'Uploading video...';
      analysisResults = null;
    });

    try {
      final bytes = await file.readAsBytes();

      final uploadUri = Uri.parse(
        'http://127.0.0.1:5000/api/upload',
      );

      final request = http.MultipartRequest(
        'POST',
        uploadUri,
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'video',
          bytes,
          filename: file.name,
        ),
      );

      final streamedResponse = await request.send();

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      final uploadData = jsonDecode(response.body);

      if (response.statusCode != 201) {
        throw Exception(
          uploadData['message'] ?? 'Video upload failed.',
        );
      }

      if (!mounted) return;

      setState(() {
        message = 'Upload successful! Starting AI analysis...';
      });

      final filename = uploadData['filename'];

      final analysisResponse = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/analyze'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'filename': filename,
        }),
      );

      final analysisData = jsonDecode(
        analysisResponse.body,
      );

      if (analysisResponse.statusCode != 200) {
        throw Exception(
          analysisData['message'] ?? 'AI analysis failed.',
        );
      }

      if (!mounted) return;

      setState(() {
        analysisResults = Map<String, dynamic>.from(
          analysisData['results'],
        );

        message = 'AI analysis completed successfully!';
        selectedVideo = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Error: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  Widget buildAnalysisResults() {
    if (analysisResults == null) {
      return const SizedBox.shrink();
    }

    final players = List<Map<String, dynamic>>.from(
      analysisResults!['players'] ?? [],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),

        const Text(
          'AI Performance Results',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 15),

SizedBox(
  width: double.infinity,
  child: ElevatedButton.icon(
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PlayerAnalysisScreen(
            analysisResults: analysisResults,
          ),
        ),
      );
    },
    icon: const Icon(Icons.analytics),
    label: const Text('View Detailed Player Analysis'),
  ),
),

        const SizedBox(height: 15),

        Row(
          children: [
            Expanded(
              child: resultCard(
                'Total Frames',
                '${analysisResults!['total_frames']}',
                Icons.video_library,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: resultCard(
                'Players Tracked',
                '${analysisResults!['total_players']}',
                Icons.people,
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        const Text(
          'Player Statistics',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        ...players.map((player) {
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.person),
              ),
              title: Text(
                'Player ID: ${player['player_id']}',
              ),
              subtitle: Text(
                'Frames detected: ${player['frames_detected']}\n'
                'Movement: ${player['total_movement_pixels']} pixels',
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget resultCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              icon,
              size: 30,
              color: Colors.greenAccent,
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Match Video'),
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Column(
            children: [
              const Icon(
                Icons.video_library,
                size: 85,
                color: Colors.greenAccent,
              ),

              const SizedBox(height: 20),

              const Text(
                'Upload Football Match Video',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              const Text(
                'Select a match video to begin AI analysis.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 30),

              ElevatedButton.icon(
                onPressed: isUploading ? null : pickVideo,
                icon: const Icon(Icons.video_file),
                label: const Text('Choose Video'),
              ),

              const SizedBox(height: 20),

              if (selectedVideo != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 35,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          selectedVideo!.name,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isUploading ? null : uploadVideo,
                  child: isUploading
                      ? const CircularProgressIndicator()
                      : const Text('Upload & Analyse'),
                ),
              ),

              const SizedBox(height: 20),

              if (message.isNotEmpty)
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: message.startsWith('AI analysis completed')
                        ? Colors.greenAccent
                        : Colors.orangeAccent,
                  ),
                ),

              buildAnalysisResults(),
            ],
          ),
        ),
      ),
    );
  }
}
