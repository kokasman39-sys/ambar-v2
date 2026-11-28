import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../database/db_helper.dart';
import 'dashboard_screen.dart';

class CoverScreen extends StatefulWidget {
  const CoverScreen({super.key});

  @override
  State<CoverScreen> createState() => _CoverScreenState();
}

class _CoverScreenState extends State<CoverScreen> {
  String _warehouseName = 'مېنىڭ ئامبىرىم';
  String? _imagePath;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final name = await DatabaseHelper.instance.getWarehouseName();
    final img = await DatabaseHelper.instance.getCoverImagePath();
    if (mounted) {
      setState(() {
        _warehouseName = name;
        _imagePath = img;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      final saved = await DatabaseHelper.instance.saveCoverImage(picked.path);
      if (mounted) setState(() => _imagePath = saved);
    }
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('يانفون رەسىم ئامبىرىدىن تاللاش'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('كامېرا بىلەن رەسىمگە تارتىش'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editNameDialog() async {
    final ctrl = TextEditingController(text: _warehouseName);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ئامبار ئىسمىنى ئۆزگەرتىش'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'ئامبار نامى', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بىكار قىلىش')),
          FilledButton(
            onPressed: () async {
              await DatabaseHelper.instance.setWarehouseName(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              _loadSettings();
            },
            child: const Text('ساقلاش'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _warehouseName,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'ئىسمىنى تەھرىرلەش',
                    onPressed: _editNameDialog,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GestureDetector(
                  onTap: _showImageOptions,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.teal.shade200, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(20),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _imagePath != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(File(_imagePath!), fit: BoxFit.cover),
                              Positioned(
                                bottom: 12,
                                left: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.camera_alt, color: Colors.white, size: 16),
                                      SizedBox(width: 6),
                                      Text('رەسىمنى ئۆزگەرتىش', style: TextStyle(color: Colors.white, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.warehouse_rounded, size: 110, color: Colors.teal.shade700),
                              const SizedBox(height: 16),
                              const Text(
                                'ئامبار رەسىمىنى قويۇش ئۈچۈن بۇ يەرنى بېسىڭ',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.teal),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                '(ئامبارىڭىزنىڭ رەسىمىنى تاللاپ قويالايسىز)',
                                style: TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DashboardScreen(warehouseName: _warehouseName)),
                    );
                  },
                  icon: const Icon(Icons.login, size: 26),
                  label: const Text('ئامبارغا كىرىش', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
