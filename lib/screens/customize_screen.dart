import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CustomizeScreen extends StatefulWidget {
  final String videoName;
  final File selectedFile;
  final String selectedTemplate;

  const CustomizeScreen({
    super.key,
    required this.videoName,
    required this.selectedFile,
    required this.selectedTemplate,
  });

  @override
  State<CustomizeScreen> createState() => _CustomizeScreenState();
}

class _CustomizeScreenState extends State<CustomizeScreen> {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _models = [];
  List<Map<String, dynamic>> _products = [];

  String? _selectedModel;
  final List<String> _selectedProducts = [];

  bool _isLoading = true;
  bool _isSubmitting = false;
  double _uploadProgress = 0;

  @override
  void initState() {
    super.initState();
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    final models = await _apiService.fetchModels();
    final products = await _apiService.fetchProducts();

    setState(() {
      _models = models;
      _products = products;
      if (_models.isNotEmpty) _selectedModel = _models.first['name'];
      _isLoading = false;
    });
  }

  Future<void> _submitJob() async {
    if (_selectedModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn người mẫu!')));
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // 1. Upload File gốc
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đang tải tệp tin lên server...')));
      String? serverPath = await _apiService.uploadMedia(widget.selectedFile);

      if (serverPath == null) throw Exception("Upload thất bại");

      // 2. Chuẩn bị JSON sản phẩm (Map danh mục -> đường dẫn file)
      Map<String, String> productMap = {};
      for (String productName in _selectedProducts) {
        try {
          final productData = _products.firstWhere((p) => p['name'] == productName);
          String category = productData['category'] ?? "PRODUCT_1";
          if (category == "Tất cả" || category.isEmpty) {
            category = "PRODUCT_1";
          }
          String fullPath = productData['full_path'] ?? "assets/inputs/products/$category/$productName";
          productMap[category] = fullPath;
        } catch (e) {
          debugPrint("Không tìm thấy dữ liệu cho sản phẩm: $productName");
        }
      }

      // 3. Gọi lệnh tạo Job
      String? jobId = await _apiService.createVideoJob(
        scriptName: widget.selectedTemplate,
        modelPath: _selectedModel!,
        uploadedMediaPath: serverPath,
        outputName: widget.videoName.endsWith(".mp4") ? widget.videoName : "${widget.videoName}.mp4",
        selectedProductsJson: jsonEncode(productMap),
      );

      if (jobId != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🚀 Đã gửi lệnh tạo video thành công! Quay lại trang chủ để xem tiến độ.')),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        throw Exception("Không nhận được Job ID từ server");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tùy chỉnh Nhân vật')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // PHẦN 1: CHỌN NGƯỜI MẪU
                const Text("1. Chọn Người mẫu (Model):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _models.length,
                    itemBuilder: (context, index) {
                      final model = _models[index];
                      bool isSelected = _selectedModel == model['name'];
                      return GestureDetector(
                        onTap: () => setState(() => _selectedModel = model['name']),
                        child: Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: isSelected ? Colors.deepPurpleAccent : Colors.grey, width: 3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                                  child: Image.network(model['thumbnail_url'], fit: BoxFit.cover),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Text(model['name'], style: const TextStyle(fontSize: 10), overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 30),

                // PHẦN 2: CHỌN SẢN PHẨM
                const Text("2. Chọn Trang phục (Products):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final product = _products[index];
                    bool isSelected = _selectedProducts.contains(product['name']);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedProducts.remove(product['name']);
                          } else {
                            _selectedProducts.add(product['name']);
                          }
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: isSelected ? Colors.green : Colors.grey, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Stack(
                          children: [
                            Column(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                    child: Image.network(product['thumbnail_url'], fit: BoxFit.cover, width: double.infinity),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(2.0),
                                  child: Text(product['name'], style: const TextStyle(fontSize: 9), overflow: TextOverflow.ellipsis),
                                ),
                              ],
                            ),
                            if (isSelected)
                              const Positioned(top: 5, right: 5, child: Icon(Icons.check_circle, color: Colors.green, size: 20)),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 100), // Khoảng trống cho nút bấm
              ],
            ),
          ),

          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: SizedBox(
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSubmitting ? null : _submitJob,
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('BẮT ĐẦU TẠO VIDEO', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
