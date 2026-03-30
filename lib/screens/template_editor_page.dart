import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class TemplateEditorPage extends StatefulWidget {
  const TemplateEditorPage({super.key});

  @override
  State<TemplateEditorPage> createState() => _TemplateEditorPageState();
}

class _TemplateEditorPageState extends State<TemplateEditorPage> {
  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();

  List<Map<String, dynamic>> _templates = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    setState(() => _isLoading = true);
    final templates = await _apiService.fetchTemplates();
    setState(() {
      _templates = templates;
      _isLoading = false;
    });
  }

  Future<void> _aiExtractFromVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final scenes = await _apiService.aiExtractScript(File(video.path));

    if (!mounted) return;
    Navigator.of(context).pop();
    if (scenes != null) {
      _openEditor(null, initialScenes: scenes);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi: AI không phân tích được video này.')));
    }
  }

  void _openEditor(String? templateName, {List<dynamic>? initialScenes}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TemplateEditForm(
        templateName: templateName,
        initialScenes: initialScenes,
        onSave: () => _loadTemplates(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biên Tập Kịch Bản', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: _aiExtractFromVideo,
            tooltip: "Lấy kịch bản từ Video bằng AI",
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _openEditor(null),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadTemplates,
        child: ListView.builder(
          itemCount: _templates.length,
          itemBuilder: (context, index) {
            final t = _templates[index];
            return ListTile(
              leading: const Icon(Icons.description, color: Colors.blueGrey),
              title: Text(t['name'].toString().replaceAll('.json', '')),
              subtitle: const Text('Kịch bản JSON'),
              trailing: const Icon(Icons.edit),
              onTap: () => _openEditor(t['name']),
            );
          },
        ),
      ),
    );
  }
}

class _TemplateEditForm extends StatefulWidget {
  final String? templateName;
  final List<dynamic>? initialScenes;
  final VoidCallback onSave;

  const _TemplateEditForm({this.templateName, this.initialScenes, required this.onSave});

  @override
  State<_TemplateEditForm> createState() => _TemplateEditFormState();
}

class _TemplateEditFormState extends State<_TemplateEditForm> {
  final ApiService _apiService = ApiService();
  final TextEditingController _nameController = TextEditingController();
  List<Map<String, dynamic>> _scenes = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.templateName != null) {
      _nameController.text = widget.templateName!.replaceAll('.json', '');
      _loadDetail();
    } else if (widget.initialScenes != null) {
      _scenes = List<Map<String, dynamic>>.from(widget.initialScenes!);
    }
  }

  Future<void> _loadDetail() async {
    final detail = await _apiService.getTemplateDetail(widget.templateName!);
    if (detail != null && mounted) {
      setState(() {
        _scenes = List<Map<String, dynamic>>.from(detail['scenes'] ?? []);
      });
    }
  }

  Future<void> _save() async {
    if (_nameController.text.isEmpty) return;
    setState(() => _isSaving = true);

    final templateData = {
      "template_id": _nameController.text.toUpperCase(),
      "template_name": _nameController.text,
      "scenes": _scenes
    };

    final ok = await _apiService.saveTemplate(templateData);
    if (ok && mounted) {
      widget.onSave();
      Navigator.pop(context);
    } else {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lưu thất bại!')));
      }
    }
  }
  void _editScene(int index) {
    final scene = Map<String, dynamic>.from(_scenes[index]);

    final nameCtrl = TextEditingController(text: scene['name']?.toString() ?? "");
    final typeCtrl = TextEditingController(text: scene['type']?.toString() ?? "ORIGINAL_CHAR");
    final durCtrl = TextEditingController(text: scene['duration']?.toString() ?? "3.0");
    final grokCtrl = TextEditingController(text: scene['grok_prompt']?.toString() ?? "");
    final nanoCtrl = TextEditingController(text: scene['nano_prompt']?.toString() ?? "");

    final List<String> sceneTypes = ["ORIGINAL_CHAR", "DRESSED_CHAR", "PRODUCT", "SCENE_ONLY"];

    showDialog(
        context: context,
        builder: (c) {
          return StatefulBuilder(
              builder: (context, setPopupState) {
                return AlertDialog(
                  title: Text("Chỉnh sửa Cảnh \${index + 1}"),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Tên cảnh")),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: sceneTypes.contains(typeCtrl.text) ? typeCtrl.text : sceneTypes[0],
                          decoration: const InputDecoration(labelText: "Loại hình ảnh"),
                          items: sceneTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                          onChanged: (val) {
                            if (val != null) setPopupState(() => typeCtrl.text = val);
                          },
                        ),
                        const SizedBox(height: 10),
                        TextField(controller: durCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Thời lượng (giây)")),
                        const SizedBox(height: 10),
                        TextField(controller: grokCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Prompt AI (Grok Video)")),
                        const SizedBox(height: 10),
                        TextField(controller: nanoCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Prompt Phụ (Nano Image)")),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(c);
                        setState(() {
                          _scenes.removeAt(index);
                        });
                      },
                      child: const Text("Xoá cảnh này", style: TextStyle(color: Colors.red)),
                    ),
                    TextButton(onPressed: () => Navigator.pop(c), child: const Text("Huỷ")),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _scenes[index] = {
                            "id": scene['id'] ?? (index + 1),
                            "name": nameCtrl.text,
                            "type": typeCtrl.text,
                            "duration": double.tryParse(durCtrl.text) ?? 3.0,
                            "grok_prompt": grokCtrl.text,
                            "nano_prompt": nanoCtrl.text,
                          };
                        });
                        Navigator.pop(c);
                      },
                      child: const Text("Lưu thay đổi"),
                    ),
                  ],
                );
              }
          );
        }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Chỉnh Sửa Kịch Bản", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ],
          ),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: "Tên Kịch Bản"),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              itemCount: _scenes.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final scene = _scenes[index];
                return ListTile(
                  title: Text("Cảnh ${index + 1}: ${scene['name'] ?? 'Chưa đặt tên'}"),
                  subtitle: Text("${scene['type']} - ${scene['duration']}s"),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editScene(index),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _scenes.add({
                        "id": _scenes.length + 1,
                        "name": "New Scene",
                        "type": "ORIGINAL_CHAR",
                        "grok_prompt": "",
                        "nano_prompt": "",
                        "duration": 3.0
                      });
                    });
                  },
                  child: const Text("Thêm Cảnh"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving ? const CircularProgressIndicator() : const Text("LƯU KỊCH BẢN"),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}
