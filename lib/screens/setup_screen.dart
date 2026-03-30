import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import 'customize_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _nameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  File? _selectedFile;
  List<String> _templates = [];
  String? _selectedTemplate;
  bool _isLoadingTemplates = true;

  @override
  void initState() {
    super.initState();
    _loadTemplates(); // Gọi API lấy template ngay khi mở màn hình
  }

  // Hàm gọi API lấy danh sách kịch bản
  Future<void> _loadTemplates() async {
    final templates = await _apiService.fetchTemplates();
    setState(() {
      _templates = templates.map((t) => t['name'].toString()).toList();
      if (_templates.isNotEmpty) {
        _selectedTemplate = _templates.first; // Chọn mặc định cái đầu tiên
      }
      _isLoadingTemplates = false;
    });
  }

  // Hàm mở thư viện chọn Ảnh hoặc Video gốc
  Future<void> _pickMedia(bool isVideo) async {
    final XFile? pickedFile = isVideo
        ? await _picker.pickVideo(source: ImageSource.gallery)
        : await _picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _selectedFile = File(pickedFile.path);
      });
    }
  }

  // Chuyển sang Màn hình 3 (Tùy chỉnh Quần áo/Nhạc)
  void _goToCustomize() {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập tên video!')));
      return;
    }
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn file mẫu (Ảnh/Video)!')));
      return;
    }
    if (_selectedTemplate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn kịch bản!')));
      return;
    }

    // CHUYỂN SANG MÀN HÌNH TÙY CHỈNH
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CustomizeScreen(
          videoName: _nameController.text,
          selectedFile: _selectedFile!,
          selectedTemplate: _selectedTemplate!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thiết lập ban đầu'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Nhập tên Video
            const Text("Tên Video đầu ra:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'VD: Video_Quang_Cao_Ao_Thun',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            // 2. Chọn File Gốc (Dáng người)
            const Text("Tải lên File gốc (Dáng người/Video):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickMedia(false), // Chọn Ảnh
                  icon: const Icon(Icons.image),
                  label: const Text('Chọn Ảnh'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () => _pickMedia(true), // Chọn Video
                  icon: const Icon(Icons.video_file),
                  label: const Text('Chọn Video'),
                ),
              ],
            ),
            if (_selectedFile != null) ...[
              const SizedBox(height: 8),
              Text("Đã chọn: ${_selectedFile!.path.split('/').last}", style: const TextStyle(color: Colors.green)),
            ],
            const SizedBox(height: 24),

            // 3. Chọn Kịch bản (Template)
            const Text("Chọn Kịch bản (Template):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            _isLoadingTemplates
                ? const Center(child: CircularProgressIndicator())
                : _templates.isEmpty
                ? const Text("Không tải được kịch bản từ Server. Hãy kiểm tra lại kết nối.", style: TextStyle(color: Colors.red))
                : DropdownButtonFormField<String>(
              value: _selectedTemplate,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: _templates.map((String template) {
                return DropdownMenuItem<String>(
                  value: template,
                  child: Text(template.replaceAll('_', ' ').replaceAll('.json', '')), // Format tên cho đẹp
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedTemplate = newValue;
                });
              },
            ),

            const SizedBox(height: 40),

            // 4. Nút Tiếp tục
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurpleAccent, foregroundColor: Colors.white),
                onPressed: _goToCustomize,
                child: const Text('Tiếp tục (Chọn Model & Quần áo)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }
}