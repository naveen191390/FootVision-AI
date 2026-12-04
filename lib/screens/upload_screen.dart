
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  static const String aiBaseUrl = 'http://127.0.0.1:5000';

  PlatformFile? selectedVideo;
  Uint8List? selectedVideoBytes;

  bool isUploading = false;
  Map<String, dynamic>? analysisResults;

  Future<void> pickVideo() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.video,
      );

      if (!mounted || file == null) return;

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedVideo = file;
        selectedVideoBytes = bytes;
        analysisResults = null;
      });
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to select video: $e');
    }
  }

  Future<void> startAnalysis() async {
    if (selectedVideo == null || selectedVideoBytes == null) {
      showMessage('Please select a video first.');
      return;
    }

    setState(() {
      isUploading = true;
      analysisResults = null;
    });

    try {
      // STEP 1: Upload video to Flask backend.
      final uploadRequest = http.MultipartRequest(
        'POST',
        Uri.parse('$aiBaseUrl/api/upload'),
      );

      uploadRequest.files.add(
        http.MultipartFile.fromBytes(
          'video',
          selectedVideoBytes!,
          filename: selectedVideo!.name,
        ),
      );

      final uploadStreamResponse = await uploadRequest.send();
      final uploadResponse =
          await http.Response.fromStream(uploadStreamResponse);

      if (uploadResponse.statusCode != 200) {
        throw Exception(
          'Video upload failed: ${uploadResponse.body}',
        );
      }

      final uploadData = jsonDecode(uploadResponse.body);

      final filename = uploadData['filename'];

      if (filename == null) {
        throw Exception('Backend did not return a filename.');
      }

      // STEP 2: Send uploaded video for AI analysis.
      final analysisResponse = await http.post(
        Uri.parse('$aiBaseUrl/api/analyze'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'filename': filename,
        }),
      );

      if (analysisResponse.statusCode != 200) {
        throw Exception(
          'Analysis failed: ${analysisResponse.body}',
        );
      }

      final result = jsonDecode(analysisResponse.body);

      if (!mounted) return;

      setState(() {
        analysisResults = Map<String, dynamic>.from(result);
      });

      showMessage('Football video analysis completed!');
    } catch (e) {
      if (!mounted) return;
      showMessage('Error: $e');
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  void removeVideo() {
    setState(() {
      selectedVideo = null;
      selectedVideoBytes = null;
      analysisResults = null;
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF16E58A),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget resultsCard() {
    final results = analysisResults!;

    final totalFrames = results['total_frames'] ?? 0;
    final totalPlayers = results['total_players'] ?? 0;
    final maxPlayers = results['max_players_in_frame'] ?? 0;

    final players = results['players'];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF10231A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF16E58A).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.analytics,
                color: Color(0xFF16E58A),
              ),
              SizedBox(width: 10),
              Text(
                'Analysis Results',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          resultItem('Total Frames', '$totalFrames'),
          resultItem('Total Player IDs', '$totalPlayers'),
          resultItem('Maximum Players in One Frame', '$maxPlayers'),

          if (players is List) ...[
            const SizedBox(height: 18),
            const Text(
              'Detected Players',
              style: TextStyle(
                color: Color(0xFF16E58A),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            if (players.isEmpty)
              const Text(
                'No players detected.',
                style: TextStyle(color: Colors.white70),
              )
            else
              ...players.map((player) {
                String playerId = 'Unknown';

                if (player is Map) {
                  playerId = (player['player_id'] ??
                          player['id'] ??
                          'Unknown')
                      .toString();
                } else {
                  playerId = player.toString();
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person,
                        color: Color(0xFF16E58A),
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Player $playerId',
                        style: const TextStyle(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  Widget resultItem(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF16E58A),
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06130E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06130E),
        elevation: 0,
        title: const Text(
          'FootVision AI',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Football Video Analysis',
              style: TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Upload a match video and analyse player tracking data using AI.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 25),

            // Video selection area.
            GestureDetector(
              onTap: isUploading ? null : pickVideo,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 35,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF10231A),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF16E58A),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.video_library,
                      color: Color(0xFF16E58A),
                      size: 50,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      selectedVideo == null
                          ? 'Select Football Video'
                          : selectedVideo!.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selectedVideo == null
                          ? 'Tap here to browse your videos'
                          : 'Video selected successfully',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (selectedVideo != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Color(0xFF16E58A),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${(selectedVideoBytes!.length / (1024 * 1024)).toStringAsFixed(2)} MB',
                      style: const TextStyle(
                        color: Colors.white70,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: isUploading ? null : removeVideo,
                    child: const Text(
                      'Remove',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 25),

            // Analyse button.
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isUploading ? null : startAnalysis,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16E58A),
                  foregroundColor: const Color(0xFF06130E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isUploading
                    ? const SizedBox(
                        height: 23,
                        width: 23,
                        child: CircularProgressIndicator(
                          color: Color(0xFF06130E),
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Text(
                        'Analyse Video',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),

            if (isUploading) ...[
              const SizedBox(height: 15),
              const Center(
                child: Text(
                  'Uploading and analysing video. Please wait...',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ],

            if (analysisResults != null) resultsCard(),
          ],
        ),
      ),
    );
  }
}
