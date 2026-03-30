import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class AssetManagerPage extends StatefulWidget {
  const AssetManagerPage({super.key});

  @override
  State<AssetManagerPage> createState() => _AssetManagerPageState();
}

class _AssetManagerPageState extends State<AssetManagerPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();

  List<Map<String, dynamic>> _models = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _templates = [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final models = await _apiService.fetchModels();
    final products = await _apiService.fetchProducts();
    final templates = await _apiService.fetchTemplates();

    if (mounted) {
      setState(() {
        _models = models;
        _products = products;
        _templates = templates;
        _isLoading = false;
      });
    }
  }

  // ==== MODEL MANAGEMENT ====
  Future<void> _uploadModel() async {
    XFile? image;
    try {
      image = await _picker.pickImage(source: ImageSource.gallery);
    } catch (e) {
      debugPrint("Lỗi ImagePicker: \$e");
      return;
    }
    if (image == null) return;

    _showLoadingDialog("Đang tải lên người mẫu...");
    bool success = await _apiService.uploadModel(File(image.path));
    if (mounted) Navigator.pop(context); // Close dialog

    _showSnackBar(success ? "Đã tải người mẫu lên thành công!" : "Lỗi tải ảnh!");
    if (success) _loadData();
  }

  Future<void> _deleteModel(String name) async {
    bool? confirm = await _showConfirmDialog("Xoá ảnh này?", "Ảnh '$name' sẽ bị xoá khỏi máy chủ.");
    if (confirm != true) return;

    _showLoadingDialog("Đang xoá...");
    bool success = await _apiService.deleteModel(name);
    if (mounted) Navigator.pop(context);

    _showSnackBar(success ? "Đã xoá thành công!" : "Xoá thất bại!");
    if (success) _loadData();
  }

  // ==== PRODUCT MANAGEMENT ====
  Future<void> _uploadProduct() async {
    XFile? image;
    try {
      image = await _picker.pickImage(source: ImageSource.gallery);
    } catch (e) {
      debugPrint("Lỗi ImagePicker: \$e");
      return;
    }
    if (image == null) return;

    String? category = await _showCategoryDialog();
    if (category == null || category.isEmpty) return;

    _showLoadingDialog("Đang tải dữ liệu trang phục...");
    bool success = await _apiService.uploadProduct(File(image.path), category);
    if (mounted) Navigator.pop(context);

    _showSnackBar(success ? "Đã tải trang phục lên thành công!" : "Lỗi tải ảnh!");
    if (success) _loadData();
  }

  Future<void> _deleteProduct(String category, String name) async {
    bool? confirm = await _showConfirmDialog("Xoá sản phẩm?", "Bạn muốn xoá '$name' khỏi '$category'?");
    if (confirm != true) return;

    _showLoadingDialog("Đang xoá...");
    bool success = await _apiService.deleteProduct(category, name);
    if (mounted) Navigator.pop(context);

    _showSnackBar(success ? "Đã xoá thành công!" : "Xoá thất bại!");
    if (success) _loadData();
  }

  // ==== TEMPLATE MANAGEMENT ====
  Future<void> _deleteTemplate(String name) async {
    bool? confirm = await _showConfirmDialog("Xoá kịch bản?", "Bạn chắc chắn muốn xoá kịch bản '$name'?");
    if (confirm != true) return;

    _showLoadingDialog("Đang xoá...");
    bool success = await _apiService.deleteTemplate(name);
    if (mounted) Navigator.pop(context);

    _showSnackBar(success ? "Đã xoá mẫu thành công!" : "Xoá thất bại!");
    if (success) _loadData();
  }

  // ==== UI UTILS ====
  void _showLoadingDialog(String msg) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(msg)),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showConfirmDialog(String title, String content) {
    return showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text("Huỷ")),
            ElevatedButton(
              onPressed: () => Navigator.pop(c, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text("Xoá"),
            ),
          ],
        )
    );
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

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Thư viện Hệ thống"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: "Người mẫu"),
            Tab(icon: Icon(Icons.checkroom), text: "Trang phục"),
            Tab(icon: Icon(Icons.description), text: "Kịch bản"),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
        controller: _tabController,
        children: [
          _buildModelGrid(),
          _buildProductGrid(),
          _buildTemplateList(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) _uploadModel();
          else if (_tabController.index == 1) _uploadProduct();
          else _showSnackBar("Không hỗ trợ tải tệp json từ app, hãy tạo qua màn 'Mẫu Video'.");
        },
        child: const Icon(Icons.add_photo_alternate),
      ),
    );
  }

  Widget _buildModelGrid() {
    if (_models.isEmpty) return const Center(child: Text("Chưa có người mẫu nào"));
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.8),
      itemCount: _models.length,
      itemBuilder: (context, index) {
        final item = _models[index];
        return Card(
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(item['thumbnail_url'], fit: BoxFit.cover),
              Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    color: Colors.black54,
                    padding: const EdgeInsets.all(4),
                    child: Text(item['name'], style: const TextStyle(color: Colors.white, fontSize: 12), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
                  )
              ),
              Positioned(
                top: 0, right: 0,
                child: IconButton(
                  icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                  onPressed: () => _deleteModel(item['name']),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductGrid() {
    if (_products.isEmpty) return const Center(child: Text("Chưa có trang phục nào"));
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, crossAxisSpacing: 6, mainAxisSpacing: 6, childAspectRatio: 0.8),
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final item = _products[index];
        return Card(
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(item['thumbnail_url'], fit: BoxFit.cover),
              Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    color: Colors.black54,
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(item['category'], style: const TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold)),
                        Text(item['name'], style: const TextStyle(color: Colors.white, fontSize: 8), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  )
              ),
              Positioned(
                top: -5, right: -5,
                child: IconButton(
                  iconSize: 20,
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteProduct(item['category'], item['name']),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildTemplateList() {
    if (_templates.isEmpty) return const Center(child: Text("Chưa có kịch bản mẫu nào"));
    return ListView.builder(
      itemCount: _templates.length,
      itemBuilder: (context, index) {
        final template = _templates[index];
        final String name = template['name'];
        return ListTile(
          leading: const Icon(Icons.description, color: Colors.blue),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          trailing: IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => _deleteTemplate(name),
          ),
        );
      },
    );
  }
}
