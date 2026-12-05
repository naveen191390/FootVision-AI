import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'player_analysis_screen.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  PlatformFile? selectedVideo;

  final homeTeamController = TextEditingController();
  final awayTeamController = TextEditingController();
  final competitionController = TextEditingController();

  bool isUploading = false;
  String statusMessage = '';

  static const Color background = Color(0xFF06130E);
  static const Color card = Color(0xFF10231A);
  static const Color green = Color(0xFF16E58A);
  static const Color muted = Color(0xFF91A69A);

  @override
  void dispose() {
    homeTeamController.dispose();
    awayTeamController.dispose();
    competitionController.dispose();
    super.dispose();
  }

  Future<void> pickVideo() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.video);

      if (!mounted || files.isEmpty) return;

      setState(() {
        selectedVideo = files.single;
        statusMessage = '';
      });
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to select video: $e');
    }
  }

  void removeVideo() {
    setState(() {
      selectedVideo = null;
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: card,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> startAnalysis() async {
    if (isUploading) return;

    if (selectedVideo == null) {
      showMessage('Please select a match video first.');
      return;
    }

    final video = selectedVideo!;

    setState(() {
      isUploading = true;
      statusMessage = 'Uploading video...';
    });

    try {
      final uploadRequest = http.MultipartRequest(
        'POST',
        ApiConfig.endpoint('/api/upload'),
      );

      final path = video.path;

      if (path != null && path.isNotEmpty) {
        uploadRequest.files.add(
          await http.MultipartFile.fromPath(
            'video',
            path,
            filename: video.name,
          ),
        );
      } else {
        final bytes = await video.readAsBytes();
        uploadRequest.files.add(
          http.MultipartFile.fromBytes('video', bytes, filename: video.name),
        );
      }

      final uploadStreamedResponse = await uploadRequest.send().timeout(
        ApiConfig.uploadTimeout,
      );

      final uploadResponse = await http.Response.fromStream(
        uploadStreamedResponse,
      );

      final uploadData = decodeResponse(uploadResponse.body);

      if (uploadData == null) {
        throw const FormatException('Invalid upload response from server.');
      }

      if (uploadResponse.statusCode != 201 ||
          uploadData['status'] != 'success') {
        throw Exception(
          errorMessage(
            uploadData,
            'Upload failed (${uploadResponse.statusCode}).',
          ),
        );
      }

      final filename = uploadData['filename'];

      if (filename is! String || filename.isEmpty) {
        throw const FormatException(
          'Upload response did not include a filename.',
        );
      }

      if (!mounted) return;

      setState(() {
        statusMessage = 'Analysing video. This may take several minutes...';
      });

      final analysisResponse = await http
          .post(
            ApiConfig.endpoint('/api/analyze'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'filename': filename}),
          )
          .timeout(ApiConfig.analysisTimeout);

      final analysisData = decodeResponse(analysisResponse.body);

      if (analysisData == null) {
        throw const FormatException('Invalid analysis response from server.');
      }

      if (analysisResponse.statusCode != 200 ||
          analysisData['status'] != 'success') {
        throw Exception(
          errorMessage(
            analysisData,
            'Analysis failed (${analysisResponse.statusCode}).',
          ),
        );
      }

      final results = analysisData['results'];

      if (results is! Map<String, dynamic> ||
          results['players'] is! List<dynamic>) {
        throw const FormatException(
          'Analysis response is missing player results.',
        );
      }

      if (!mounted) return;

      setState(() {
        statusMessage = 'Analysis complete.';
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlayerAnalysisScreen(analysisResults: results),
        ),
      );
    } on FormatException catch (e) {
      handleFailure(e.message);
    } catch (e) {
      handleFailure(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  Map<String, dynamic>? decodeResponse(String body) {
    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  String errorMessage(Map<String, dynamic> data, String fallback) {
    final message = data['message'];

    if (message is String && message.isNotEmpty) {
      return message;
    }

    return fallback;
  }

  void handleFailure(String error) {
    if (!mounted) return;

    setState(() {
      statusMessage = error;
    });

    showMessage(error);
  }

  Widget sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(fontSize: 13, color: muted)),
      ],
    );
  }

  Widget inputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: muted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: muted),
            prefixIcon: Icon(icon, color: green, size: 20),
            filled: true,
            fillColor: background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 17,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFF203D2D)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: green, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  Widget uploadCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF254534)),
      ),
      child: Column(
        children: [
          Container(
            height: 75,
            width: 75,
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.video_collection_outlined,
              color: green,
              size: 39,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Upload Match Footage',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a football match video for AI-powered performance analysis.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 22),

          if (selectedVideo == null) ...[
            OutlinedButton.icon(
              onPressed: isUploading ? null : pickVideo,
              icon: const Icon(Icons.folder_open),
              label: const Text('Browse Videos'),
              style: OutlinedButton.styleFrom(
                foregroundColor: green,
                side: const BorderSide(color: green),
                padding: const EdgeInsets.symmetric(
                  horizontal: 27,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'Supported formats: MP4, MOV, AVI, MKV',
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: green.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.video_file, color: green, size: 35),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedVideo!.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${selectedVideo!.extension?.toUpperCase() ?? 'VIDEO'} • Video selected',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: removeVideo,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            TextButton.icon(
              onPressed: pickVideo,
              icon: const Icon(Icons.refresh, color: green),
              label: const Text('Change Video', style: TextStyle(color: green)),
            ),
          ],
        ],
      ),
    );
  }

  Widget analysisFeatures() {
    final features = [
      'Player Detection',
      'Individual Player Tracking',
      'Movement Statistics',
      'Performance Insights',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI ANALYSIS FEATURES',
            style: TextStyle(
              color: green,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),
          ...features.map(
            (feature) => Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: green, size: 19),
                  const SizedBox(width: 11),
                  Text(
                    feature,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget matchInformation() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          inputField(
            label: 'Home Team',
            hint: 'Enter home team name',
            controller: homeTeamController,
            icon: Icons.shield_outlined,
          ),
          const SizedBox(height: 18),
          inputField(
            label: 'Away Team',
            hint: 'Enter away team name',
            controller: awayTeamController,
            icon: Icons.shield,
          ),
          const SizedBox(height: 18),
          inputField(
            label: 'Competition',
            hint: 'e.g. FIFA World Cup',
            controller: competitionController,
            icon: Icons.emoji_events_outlined,
          ),
        ],
      ),
    );
  }

  Widget analyseButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: isUploading ? null : startAnalysis,
        style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: background,
          disabledBackgroundColor: muted,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isUploading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: background,
                ),
              )
            else
              const Icon(Icons.analytics_outlined),
            const SizedBox(width: 10),
            Text(
              isUploading ? 'Analysing...' : 'Start Match Analysis',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (!isUploading) ...[
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        title: const Text(
          'New Match Analysis',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Analyse Your Match',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Upload footage and prepare your football performance report.',
                    style: TextStyle(color: muted, fontSize: 14),
                  ),
                  const SizedBox(height: 27),

                  sectionTitle(
                    'Match Video',
                    'Select the video you want to analyse.',
                  ),
                  const SizedBox(height: 14),
                  uploadCard(),

                  const SizedBox(height: 28),

                  sectionTitle(
                    'Match Information',
                    'Add details about the match.',
                  ),
                  const SizedBox(height: 14),
                  matchInformation(),

                  const SizedBox(height: 28),

                  sectionTitle(
                    'Analysis Capabilities',
                    'FootVision AI analysis modules.',
                  ),
                  const SizedBox(height: 14),
                  analysisFeatures(),

                  const SizedBox(height: 25),
                  analyseButton(),

                  const SizedBox(height: 15),
                  if (statusMessage.isNotEmpty)
                    Center(
                      child: Text(
                        statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: muted, fontSize: 11),
                      ),
                    ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
