import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import 'video_player_screen.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _jobs = [];
  bool _isLoading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
    // Tự động làm mới mỗi 10 giây
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _fetchHistory(showLoading: false);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchHistory({bool showLoading = true}) async {
    if (showLoading) setState(() => _isLoading = true);
    final history = await _apiService.fetchJobsHistory();
    if (mounted) {
      setState(() {
        _jobs = history;
        _isLoading = false;
      });
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể mở liên kết: $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch Sử Video', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _fetchHistory(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _jobs.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text("Chưa có video nào được tạo.", style: TextStyle(color: Colors.grey)),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _fetchHistory,
        child: ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: _jobs.length,
          itemBuilder: (context, index) {
            final job = _jobs[index];
            return _buildJobCard(job);
          },
        ),
      ),
    );
  }

  Widget _buildJobCard(Map<String, dynamic> job) {
    final status = job['status']?.toString().toLowerCase() ?? 'unknown';
    final isCompleted = status == 'success' || status == 'completed';
    final isProcessing = status == 'progress' || status == 'processing';

    Color statusColor = Colors.grey;
    String statusText = "Đang chờ";

    if (isCompleted) {
      statusColor = Colors.green;
      statusText = "Hoàn thành";
    } else if (isProcessing) {
      statusColor = Colors.orange;
      statusText = "Đang xử lý";
    } else if (status == 'failure' || status == 'error') {
      statusColor = Colors.red;
      statusText = "Lỗi";
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: statusColor.withOpacity(0.1),
              child: Icon(
                isCompleted ? Icons.check_circle : (isProcessing ? Icons.sync : Icons.hourglass_empty),
                color: statusColor,
              ),
            ),
            title: Text(
              job['output_name'] ?? "Video không tên",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(job['created_at'] ?? ""),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.redAccent),
                  tooltip: "Dừng & Xoá",
                  onPressed: () async {
                    bool? ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text("Xác nhận Xoá"),
                        content: Text(isProcessing
                            ? "Video này đang được AI làm dở. Bạn có thật sự muốn ÉP DỪNG tiến trình và xoá nó không?"
                            : "Bạn có muốn xoá lịch sử Video này khỏi danh sách không?"),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text("Huỷ")),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text("Đồng ý xoá", style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (ok == true && job['job_id'] != null) {
                      await _apiService.deleteJob(job['job_id']);
                      _fetchHistory(showLoading: true);
                    }
                  },
                ),
              ],
            ),
          ),
          if (isCompleted)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  if (job['video_url'] != null && job['video_url'] != "")
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => VideoPlayerScreen(
                                videoUrl: job['video_url'],
                                videoTitle: job['output_name'] ?? "Video \${job['job_id'] ?? ''}",
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: const Text("Xem Video"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurpleAccent,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  if (job['drive_link'] != null && job['drive_link'] != "") ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _launchUrl(job['drive_link']),
                        icon: const Icon(Icons.cloud_done),
                        label: const Text("Google Drive"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.deepPurpleAccent,
                          side: const BorderSide(color: Colors.deepPurpleAccent),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else if (isProcessing)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }
}
