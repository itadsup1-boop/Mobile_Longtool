import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import 'dart:convert';
import 'job_status_screen.dart';

class VideoCreationWizard extends StatefulWidget {
  const VideoCreationWizard({super.key});

  @override
  State<VideoCreationWizard> createState() => _VideoCreationWizardState();
}

class _VideoCreationWizardState extends State<VideoCreationWizard> {
  final ApiService _apiService = ApiService();
  final PageController _pageController = PageController();
  final TextEditingController _titleController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  int _currentStep = 0;
  final int _totalSteps = 5;

  // Selections
  dynamic _selectedReference;
  List<dynamic> _selectedProducts = [];
  Map<String, dynamic>? _selectedTemplate;
  Map<String, dynamic>? _selectedAudio;

  // Data from server
  List<Map<String, dynamic>> _models = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _templates = [];
  List<Map<String, dynamic>> _audios = [];
  List<String> _categories = ["Tất cả"];
  String _selectedCategory = "Tất cả";

  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _apiService.fetchModels(),
        _apiService.fetchProducts(),
        _apiService.fetchTemplates(),
        _apiService.fetchAudios(),
        _apiService.fetchCategories(),
      ]);

      setState(() {
        _models = List<Map<String, dynamic>>.from(results[0]);
        _products = List<Map<String, dynamic>>.from(results[1]);
        _templates = List<Map<String, dynamic>>.from(results[2]);
        _audios = List<Map<String, dynamic>>.from(results[3]);
        _categories = ["Tất cả", ...List<String>.from(results[4])];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading data: $e");
      setState(() => _isLoading = false);
    }
  }

  void _nextPage() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    }
  }

  void _previousPage() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    }
  }

  Future<String?> _showCategoryDialog() {
    final List<Map<String, String>> predefinedCategories = [
      {'id': 'ao', 'label': 'Áo'},
      {'id': 'quan', 'label': 'Quần'},
      {'id': 'giay', 'label': 'Giày'},
      {'id': 'mu', 'label': 'Mũ'},
      {'id': 'vay', 'label': 'Váy'},
      {'id': 'phu_kien', 'label': 'Phụ kiện'},
      {'id': 'khac', 'label': 'Khác (Nhập tay)'},
    ];

    return showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text("Phân loại trang phục", style: TextStyle(fontWeight: FontWeight.bold)),
        children: predefinedCategories.map((cat) {
          return SimpleDialogOption(
            onPressed: () async {
              if (cat['id'] == 'khac') {
                // Mở hộp thoại nhập tay
                Navigator.pop(c);
                String? manualCat = await _showManualCategoryDialog();
                if (manualCat != null && manualCat.isNotEmpty) {
                  if (mounted) Navigator.pop(c, manualCat);
                }
              } else {
                Navigator.pop(c, cat['id']);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
              child: Row(
                children: [
                  const Icon(Icons.category, color: Colors.deepPurpleAccent, size: 20),
                  const SizedBox(width: 16),
                  Text(cat['label']!, style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<String?> _showManualCategoryDialog() {
    TextEditingController controller = TextEditingController();
    return showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text("Tạo danh mục mới"),
          content: TextField(controller: controller, decoration: const InputDecoration(hintText: "Nhập tên danh mục không dấu (vd: tui_xach)")),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, null), child: const Text("Huỷ")),
            ElevatedButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: const Text("Xác nhận")),
          ],
        )
    );
  }

  Future<void> _pickMedia(bool isReference) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile == null) return;

      File fileToUpload = File(pickedFile.path);
      String fileName = fileToUpload.path.split('/').last;

      if (isReference) {
        showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));
        bool ok = await _apiService.uploadModel(fileToUpload);
        if (mounted) Navigator.pop(context);

        if (ok) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lưu ảnh mẫu lên Server thành công!")));
          await _loadAllData();
          setState(() {
            try {
              _selectedReference = _models.firstWhere((element) => element['name'] == fileName);
            } catch(_) {}
          });
        }
      } else {
        String? cat = await _showCategoryDialog();
        if (cat == null || cat.isEmpty) return;

        showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));
        bool ok = await _apiService.uploadProduct(fileToUpload, cat);
        if (mounted) Navigator.pop(context);

        if (ok) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lưu trang phục lên Server thành công!")));
          await _loadAllData();
          setState(() {
            if (!_categories.contains(cat)) _categories.add(cat);
            _selectedCategory = cat; // Chuyển Tab danh mục luôn
            try {
              var newProd = _products.firstWhere((p) => p['name'] == fileName && p['category'] == cat);
              if (!_selectedProducts.any((sp) => sp is Map && sp['name'] == fileName)) {
                _selectedProducts.add(newProd);
              }
            } catch(_) {}
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi chụp/chọn ảnh: $e");
    }
  }

  bool _isStepValid() {
    switch (_currentStep) {
      case 0: return _selectedReference != null;
      case 1: return _selectedProducts.isNotEmpty;
      case 2: return _selectedTemplate != null;
      case 3: return _selectedAudio != null;
      default: return true;
    }
  }

  Future<void> _submitJob() async {
    setState(() => _isSubmitting = true);
    try {
      String? refPath;
      if (_selectedReference is Map) {
        refPath = "assets/inputs/images/${_selectedReference['name']}";
      }

      // Xử lý danh sách sản phẩm (Tất cả đều là API map rồi)
      Map<String, String> selectedProductsMap = {};

      for (var item in _selectedProducts) {
        if (item is Map) {
          // Lấy đúng danh mục làm key (ao, quan, vay...) để Python backend đọc được
          String key = item['category'];
          // Nếu lỡ chọn nhiều cái cùng loại (vd: 2 cái áo), thêm số đánh thứ tự
          if (selectedProductsMap.containsKey(key)) {
            key = "\${key}_2";
          }
          String path = item['full_path'] ?? "assets/inputs/products/\${item['category']}/\${item['name']}";
          selectedProductsMap[key] = path;
        }
      }

      final jobId = await _apiService.createVideoJob(
        scriptName: _selectedTemplate!['name'],
        modelPath: refPath ?? "",
        audioPath: _selectedAudio?['name'],
        uploadedMediaPath: null,
        outputName: _titleController.text.isEmpty ? "Video_Created.mp4" : "${_titleController.text}.mp4",
        overlayText: _titleController.text,
        selectedProductsJson: jsonEncode(selectedProductsMap),
      );

      if (jobId != null) {
        if (!mounted) return;
        // Chuyển sang màn hình theo dõi tiến độ
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => JobStatusScreen(jobId: jobId)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessDialog(String jobId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Đã thêm vào hàng chờ!"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 60),
            const SizedBox(height: 16),
            Text("Job ID: $jobId"),
            const Text("Hệ thống đang xử lý video của bạn. Bạn sẽ nhận được thông báo khi hoàn tất."),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Bước ${_currentStep + 1} / $_totalSteps", style: const TextStyle(fontWeight: FontWeight.bold)),
        leading: _currentStep > 0
            ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: _previousPage)
            : null,
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: (_currentStep + 1) / _totalSteps),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1(), // Ref Photo
                _buildStep2(), // Product Photo
                _buildStep3(), // Template
                _buildStep4(), // Music
                _buildStep5(), // Title & Submit
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _isStepValid()
          ? FloatingActionButton.extended(
        onPressed: _currentStep == _totalSteps - 1 ? (_isSubmitting ? null : _submitJob) : _nextPage,
        label: _isSubmitting
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(_currentStep == _totalSteps - 1 ? "Hoàn tất" : "Tiếp theo"),
        icon: _currentStep == _totalSteps - 1 ? const Icon(Icons.done_all) : const Icon(Icons.chevron_right),
        backgroundColor: Colors.deepPurpleAccent,
      )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildStep1() {
    return _buildMediaGrid(
      title: "Chọn Ảnh Mẫu (Reference)",
      items: _models,
      onUpload: () => _pickMedia(true),
      isSelected: (item) => _selectedReference is Map && _selectedReference['name'] == item['name'],
      onSelect: (item) {
        setState(() {
          _selectedReference = (_selectedReference is Map && _selectedReference['name'] == item['name']) ? null : item;
        });
      },
      isUploadSelected: false,
      onDelete: (item) async {
        bool? ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text("Xác nhận xóa"),
              content: Text("Xóa ảnh mẫu '\${item['name']}' khỏi hệ thống?"),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text("Hủy")),
                ElevatedButton(onPressed: () => Navigator.pop(c, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: const Text("Xóa")),
              ],
            )
        );
        if (ok == true) {
          showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));
          bool success = await _apiService.deleteModel(item['name']);
          if (mounted) Navigator.pop(context);
          if (success) {
            if (_selectedReference is Map && _selectedReference['name'] == item['name']) {
              setState(() => _selectedReference = null);
            }
            await _loadAllData();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi không thể xoá.")));
          }
        }
      },
    );
  }

  Widget _buildStep2() {
    List<Map<String, dynamic>> filteredProducts = _selectedCategory == "Tất cả"
        ? _products
        : _products.where((p) => p['category'] == _selectedCategory).toList();

    return _buildMediaGrid(
      title: "Chọn Ảnh Sản Phẩm",
      items: filteredProducts,
      onUpload: () => _pickMedia(false),
      isSelected: (item) => _selectedProducts.any((p) => p is Map && p['name'] == item['name']),
      onSelect: (item) {
        setState(() {
          bool exists = _selectedProducts.any((p) => p is Map && p['name'] == item['name']);
          if (exists) {
            _selectedProducts.removeWhere((p) => p is Map && p['name'] == item['name']);
          } else {
            _selectedProducts.add(item);
          }
        });
      },
      isUploadSelected: false,
      headerExtension: _buildCategoryFilter(),
      onDelete: (item) async {
        bool? ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text("Xác nhận xóa"),
              content: Text("Xóa trang phục '\${item['name']}' khỏi hệ thống?"),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text("Hủy")),
                ElevatedButton(onPressed: () => Navigator.pop(c, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: const Text("Xóa")),
              ],
            )
        );
        if (ok == true) {
          showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));
          bool success = await _apiService.deleteProduct(item['category'], item['name']);
          if (mounted) Navigator.pop(context);
          if (success) {
            setState(() {
              _selectedProducts.removeWhere((p) => p is Map && p['name'] == item['name']);
            });
            await _loadAllData();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi không thể xoá.")));
          }
        }
      },
    );
  }

  // Helper để hiển thị tên danh mục đẹp hơn
  String _getCategoryLabel(String category) {
    switch (category.toLowerCase()) {
      case 'ao': return 'Áo';
      case 'quan': return 'Quần';
      case 'giay': return 'Giày';
      case 'mu': return 'Mũ';
      case 'vay': return 'Váy';
      case 'phu_kien': return 'Phụ kiện';
      default: return category;
    }
  }

  Widget _buildCategoryFilter() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          bool isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(_getCategoryLabel(cat)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedCategory = cat);
                }
              },
              selectedColor: Colors.deepPurpleAccent.withOpacity(0.3),
              checkmarkColor: Colors.deepPurpleAccent,
            ),
          );
        },
      ),
    );
  }

  Widget _buildStep3() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text("Chọn Kịch Bản (Template)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _templates.length,
            itemBuilder: (context, index) {
              final t = _templates[index];
              bool isSel = _selectedTemplate?['name'] == t['name'];
              return Card(
                color: isSel ? Colors.deepPurpleAccent.withOpacity(0.2) : null,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(t['name'].replaceAll('.json', '').replaceAll('_', ' ').toUpperCase()),
                  leading: const Icon(Icons.description),
                  trailing: isSel ? const Icon(Icons.check_circle, color: Colors.deepPurpleAccent) : null,
                  onTap: () => setState(() => _selectedTemplate = t),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text("Chọn Nhạc Nền", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _audios.length,
            itemBuilder: (context, index) {
              final a = _audios[index];
              bool isSel = _selectedAudio?['name'] == a['name'];
              return Card(
                color: isSel ? Colors.deepPurpleAccent.withOpacity(0.2) : null,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(a['name']),
                  leading: const Icon(Icons.music_note),
                  trailing: isSel ? const Icon(Icons.check_circle, color: Colors.deepPurpleAccent) : null,
                  onTap: () => setState(() => _selectedAudio = a),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStep5() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.rocket_launch, size: 80, color: Colors.deepPurpleAccent),
          const SizedBox(height: 24),
          const Text("Sẵn sàng tạo video!", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          const Text("Nhập tiêu đề cho video của bạn (không bắt buộc):", textAlign: TextAlign.center),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: "Tiêu đề video",
              border: OutlineInputBorder(),
              hintText: "VD: My Awesome Video",
            ),
          ),
          const SizedBox(height: 32),
          const Text("Sau khi ấn nút, video sẽ được đưa vào hàng chờ xử lý.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildMediaGrid({
    required String title,
    required List<Map<String, dynamic>> items,
    required VoidCallback onUpload,
    required bool Function(Map<String, dynamic>) isSelected,
    required Function(Map<String, dynamic>) onSelect,
    required bool isUploadSelected,
    Widget? headerExtension,
    Function(Map<String, dynamic>)? onDelete,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: onUpload,
                    icon: const Icon(Icons.upload),
                    label: Text(isUploadSelected ? "Đã chọn từ máy" : "Tải lên"),
                    style: TextButton.styleFrom(foregroundColor: isUploadSelected ? Colors.green : Colors.deepPurpleAccent),
                  ),
                ],
              ),
              if (headerExtension != null) ...[
                const SizedBox(height: 8),
                headerExtension,
              ],
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              bool isSel = isSelected(item);
              return GestureDetector(
                onTap: () => onSelect(item),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: isSel ? Colors.deepPurpleAccent : Colors.transparent, width: 4),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(item['thumbnail_url'], fit: BoxFit.cover),
                        if (isSel)
                          const Positioned(
                            top: 8,
                            right: 8,
                            child: Icon(Icons.check_circle, color: Colors.deepPurpleAccent, size: 28),
                          ),
                        if (onDelete != null)
                          Positioned(
                            top: -5,
                            left: -5,
                            child: IconButton(
                              iconSize: 20,
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () => onDelete(item),
                            ),
                          ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            color: Colors.black54,
                            padding: const EdgeInsets.all(4),
                            child: Text(item['name'], style: const TextStyle(fontSize: 10, color: Colors.white), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
