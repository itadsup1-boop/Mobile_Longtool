import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  // Đã cập nhật theo ipconfig của bạn: 192.168.1.13
  // Nếu dùng giả lập Android, bạn có thể thử "http://10.0.2.2:8000" nếu IP LAN không chạy
  final String baseUrl = "http://192.168.1.13:8000";
  final Dio _dio = Dio();

  // 1. Lấy danh sách Kịch bản (Templates)
  Future<List<Map<String, dynamic>>> fetchTemplates() async {
    try {
      final response = await _dio.get("$baseUrl/api/templates");
      return List<Map<String, dynamic>>.from(response.data['data']);
    } catch (e) {
      debugPrint("Lỗi lấy template: $e");
      return [];
    }
  }

  // 1.1 Chi tiết kịch bản
  Future<Map<String, dynamic>?> getTemplateDetail(String name) async {
    try {
      final response = await _dio.get("$baseUrl/api/templates/$name");
      return response.data['data'];
    } catch (e) {
      debugPrint("Lỗi chi tiết template: $e");
      return null;
    }
  }

  // 1.2 Lưu kịch bản
  Future<bool> saveTemplate(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post("$baseUrl/api/templates", data: data);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Lỗi lưu template: $e");
      return false;
    }
  }

  // 1.3 Xóa kịch bản
  Future<bool> deleteTemplate(String name) async {
    try {
      final response = await _dio.delete("$baseUrl/api/templates/$name");
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Lỗi xóa template: $e");
      return false;
    }
  }

  // 1.4 AI Phân tích video thành kịch bản
  Future<List<dynamic>?> aiExtractScript(File videoFile) async {
    try {
      String fileName = videoFile.path.split('/').last;
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(videoFile.path, filename: fileName),
      });

      final response = await _dio.post(
        "$baseUrl/api/ai/extract_script",
        data: formData,
        options: Options(receiveTimeout: const Duration(minutes: 5)),
      );
      return response.data['data'];
    } catch (e) {
      debugPrint("Lỗi AI extract: $e");
      return null;
    }
  }

  // 2. Upload Video/Ảnh gốc từ điện thoại lên Server
  Future<String?> uploadMedia(File file) async {
    try {
      String fileName = file.path.split('/').last;
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(file.path, filename: fileName),
      });

      final response = await _dio.post(
        "$baseUrl/api/upload",
        data: formData,
        options: Options(
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 1),
        ),
      );

      return response.data['local_path'];
    } catch (e) {
      debugPrint("Lỗi Upload: $e");
      return null;
    }
  }

  // 3. Lấy danh sách Người mẫu (Models)
  Future<List<Map<String, dynamic>>> fetchModels() async {
    try {
      final response = await _dio.get("$baseUrl/api/models");
      return List<Map<String, dynamic>>.from(response.data['data']);
    } catch (e) {
      debugPrint("Lỗi lấy models: $e");
      return [];
    }
  }

  // 4. Lấy danh sách Sản phẩm (Products)
  Future<List<Map<String, dynamic>>> fetchProducts() async {
    try {
      final response = await _dio.get("$baseUrl/api/products");
      return List<Map<String, dynamic>>.from(response.data['data']);
    } catch (e) {
      debugPrint("Lỗi lấy products: $e");
      return [];
    }
  }

  // 5. Lấy danh sách Âm nhạc (Audios)
  Future<List<Map<String, dynamic>>> fetchAudios() async {
    try {
      final response = await _dio.get("$baseUrl/api/audios");
      return List<Map<String, dynamic>>.from(response.data['data']);
    } catch (e) {
      debugPrint("Lỗi lấy audios: $e");
      return [];
    }
  }

  // 5.1 Lấy danh sách Danh mục sản phẩm
  Future<List<String>> fetchCategories() async {
    try {
      final response = await _dio.get("$baseUrl/api/categories");
      return List<String>.from(response.data['data']);
    } catch (e) {
      debugPrint("Lỗi lấy categories: $e");
      return [];
    }
  }

  // 6. Gọi lệnh Tạo Video (Create Job)
  Future<String?> createVideoJob({
    required String scriptName,
    required String modelPath,
    String? audioPath,
    String? uploadedMediaPath,
    required String outputName,
    String? overlayText,
    String? selectedProductsJson,
  }) async {
    try {
      FormData formData = FormData.fromMap({
        "script_path": scriptName.startsWith("assets") ? scriptName : "assets/inputs/templates/$scriptName",
        "image_path": modelPath.startsWith("assets") ? modelPath : "assets/inputs/images/$modelPath",
        "audio_path": audioPath != null ? (audioPath.contains("/") ? audioPath : "assets/inputs/audios/$audioPath") : null,
        "voice_path": uploadedMediaPath,
        "output_name": outputName,
        "overlay_text": overlayText ?? "",
        "selected_products": selectedProductsJson ?? "{}",
      });

      final response = await _dio.post("$baseUrl/api/create_job", data: formData);
      return response.data['job_id'];
    } catch (e) {
      debugPrint("Lỗi tạo Job: $e");
      return null;
    }
  }

  // 7. Kiểm tra trạng thái Job
  Future<Map<String, dynamic>> checkStatus(String jobId) async {
    try {
      final response = await _dio.get("$baseUrl/api/status/$jobId");
      return response.data;
    } catch (e) {
      return {"status": "error", "message": e.toString()};
    }
  }

  // 8. Lấy toàn bộ lịch sử Job
  Future<List<Map<String, dynamic>>> fetchJobsHistory() async {
    try {
      final response = await _dio.get("$baseUrl/api/jobs");
      return List<Map<String, dynamic>>.from(response.data['data']);
    } catch (e) {
      debugPrint("Lỗi lấy lịch sử: $e");
      return [];
    }
  }

  // 8.1 Huỷ và xoá Job
  Future<bool> deleteJob(String jobId) async {
    try {
      final response = await _dio.delete("$baseUrl/api/jobs/$jobId");
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Lỗi Xóa Job: $e");
      return false;
    }
  }

  // ==========================================
  // 9. QUẢN LÝ TÀI NGUYÊN (CRUD)
  // ==========================================

  // 9.1 Upload Người mẫu
  Future<bool> uploadModel(File file) async {
    try {
      String fileName = file.path.split('/').last;
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(file.path, filename: fileName),
      });
      final response = await _dio.post("$baseUrl/api/models", data: formData);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Lỗi Upload Model: $e");
      return false;
    }
  }

  // 9.2 Xoá Người mẫu
  Future<bool> deleteModel(String name) async {
    try {
      final response = await _dio.delete("$baseUrl/api/models/$name");
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Lỗi Xoá Model: $e");
      return false;
    }
  }

  // 9.3 Upload Trang phục
  Future<bool> uploadProduct(File file, String category) async {
    try {
      String fileName = file.path.split('/').last;
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(file.path, filename: fileName),
      });
      final response = await _dio.post("$baseUrl/api/products/$category", data: formData);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Lỗi Upload Product: $e");
      return false;
    }
  }

  // 9.4 Xoá Trang phục
  Future<bool> deleteProduct(String category, String name) async {
    try {
      final response = await _dio.delete("$baseUrl/api/products/$category/$name");
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Lỗi Xoá Product: $e");
      return false;
    }
  }
}

