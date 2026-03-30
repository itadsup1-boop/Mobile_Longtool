import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'video_player_screen.dart';
import '../services/api_service.dart';

class JobStatusScreen extends StatefulWidget {
  final String jobId;
  const JobStatusScreen({super.key, required this.jobId});

  @override
  State<JobStatusScreen> createState() => _JobStatusScreenState();
}

class _JobStatusScreenState extends State<JobStatusScreen> {
  final ApiService _apiService = ApiService();
  Timer? _timer;

  String _status = "pending";
  int _progress = 0;
  String _message = "Đang kết nối tới server...";
  String? _videoUrl;
  String? _driveLink;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      final statusData = await _apiService.checkStatus(widget.jobId);
      if (mounted) {
        setState(() {
          _status = statusData['status'] ?? "pending";
          _progress = (statusData['progress'] ?? 0).toInt();
          _message = statusData['current_status'] ?? statusData['message'] ?? "Đang xử lý...";

          if (_status == "completed") {
            _timer?.cancel();
            _videoUrl = statusData['video_url'];
            _driveLink = statusData['drive_link'];
          } else if (_status == "failed" || _status == "error") {
            _timer?.cancel();
            _message = "Lỗi: ${statusData['error'] ?? 'Không xác định'}";
          }
        });
      }
    });
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể mở URL: $url')));
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDone = _status == "completed";
    bool hasFailed = _status == "failed" || _status == "error";

    return Scaffold(
      appBar: AppBar(title: const Text("Tiến độ xử lý")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!isDone && !hasFailed) ...[
                const SizedBox(height: 40),
                const CircularProgressIndicator(strokeWidth: 8),
                const SizedBox(height: 32),
                Text("$_progress%", style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
                Text(_message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              ],
              if (isDone) ...[
                const SizedBox(height: 40),
                const Icon(Icons.check_circle, color: Colors.green, size: 80),
                const SizedBox(height: 16),
                const Text("Video Đã Hoàn Tất!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: _videoUrl != null ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => VideoPlayerScreen(
                          videoUrl: _videoUrl!,
                          videoTitle: "Xem Video \${widget.jobId.substring(0, 8)}...",
                        ),
                      ),
                    );
                  } : null,
                  icon: const Icon(Icons.play_circle_fill),
                  label: const Text("Xem Video"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _driveLink != null && _driveLink!.isNotEmpty ? () => _launchUrl(_driveLink!) : null,
                  icon: const Icon(Icons.cloud_done),
                  label: const Text("Xem trên Google Drive"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                ),
              ],
              if (hasFailed) ...[
                const SizedBox(height: 40),
                const Icon(Icons.error, color: Colors.red, size: 80),
                const SizedBox(height: 16),
                const Text("Xử lý thất bại", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 60),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text("Quay lại màn hình chính"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
