import 'package:flutter/material.dart';
import 'setup_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Map<String, String>> generatedVideos = [
    {
      "title": "Video Trend Nhịp Điệu",
      "date": "29/03/2026",
      "thumbnail": "https://picsum.photos/400/200",
      "status": "Hoàn thành"
    },
    {
      "title": "Giới thiệu Áo Sơ Mi",
      "date": "28/03/2026",
      "thumbnail": "https://picsum.photos/400/201",
      "status": "Hoàn thành"
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý Video AI', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: generatedVideos.isEmpty
          ? const Center(child: Text("Chưa có video nào. Hãy tạo mới!"))
          : ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: generatedVideos.length,
        itemBuilder: (context, index) {
          final video = generatedVideos[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16.0),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: InkWell(
              onTap: () {
                // TODO: Click vào sẽ mở Video Player
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Mở trình phát cho: ${video["title"]}')),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ảnh Thumbnail
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.network(
                        video["thumbnail"]!,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                      // Icon Play đè lên ảnh
                      const Icon(Icons.play_circle_fill, size: 60, color: Colors.white70),
                    ],
                  ),
                  // Thông tin Video
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(video["title"]!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(video["date"]!, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                        Chip(
                          label: Text(video["status"]!, style: const TextStyle(fontSize: 12)),
                          backgroundColor: Colors.green.withOpacity(0.2),
                          side: BorderSide.none,
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      // Nút Tạo Mới nổi bật ở góc dưới
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Chuyển hướng sang Màn hình 2 (SetupScreen)
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SetupScreen()),
          );
        },
        icon: const Icon(Icons.video_call),
        label: const Text('Tạo Video Mới'),
        backgroundColor: Colors.deepPurpleAccent,
        foregroundColor: Colors.white,
      ),
    );
  }
}