import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:gallery/pages/ai_chat_screen.dart';
import 'package:gallery/services/ai_service.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

class PhotoDetailScreen extends StatefulWidget {
  final List<AssetEntity> assets;
  final int initialIndex;

  const PhotoDetailScreen({
    super.key,
    required this.assets,
    required this.initialIndex,
  });

  @override
  State<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends State<PhotoDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;

  bool _isProcessing = false;
  String _aiResult = '';
  double _rotation = 0;
  bool _flipHorizontal = false;
  bool _flipVertical = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _runAIEnhance() async {
    setState(() {
      _isProcessing = true;
      _aiResult = '';
    });

    final file = await widget.assets[_currentIndex].file;

    if (!mounted || file == null) {
      setState(() => _isProcessing = false);
      return;
    }

    final result = await AIService.enhanceImageWithGemini(file);

    if (!mounted) return;

    setState(() {
      _isProcessing = false;
      _aiResult = result;
    });

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black.withValues(alpha: 0.88),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI Enhancement Suggestions',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    _aiResult,
                    style: const TextStyle(color: Colors.white70, height: 1.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveCurrentImage({bool saveOriginal = false}) async {
    final asset = widget.assets[_currentIndex];
    final file = await asset.file;

    if (file == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to save this photo right now.')),
      );
      return;
    }

    try {
      setState(() => _isProcessing = true);

      final rawBytes = await file.readAsBytes();
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) {
        throw Exception('Could not decode image');
      }

      var edited = decoded;
      if (_rotation != 0) {
        edited = img.copyRotate(
          edited,
          angle: (_rotation * 180 / pi).round(),
        );
      }
      if (_flipHorizontal) {
        edited = img.flipHorizontal(edited);
      }
      if (_flipVertical) {
        edited = img.flipVertical(edited);
      }

      final outputBytes = img.encodeJpg(edited, quality: 95);

      if (saveOriginal) {
        await PhotoManager.editor.saveImage(
          outputBytes,
          title: asset.title ?? 'edited_photo',
          filename: '${asset.title ?? 'edited_photo'}.jpg',
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved to gallery.')),
        );
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final saveDir = Directory(p.join(directory.path, 'edited_images'));
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final outputFile = File(
        p.join(
          saveDir.path,
          '${asset.title ?? 'photo'}_copy_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );
      await outputFile.writeAsBytes(outputBytes);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved copy to ${outputFile.path}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _resetEdits() {
    setState(() {
      _rotation = 0;
      _flipHorizontal = false;
      _flipVertical = false;
    });
  }

  Future<void> _openChatWithPhoto() async {
    final file = await widget.assets[_currentIndex].file;
    if (file == null) return;

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AIChatScreen(
          initialImageFile: file,
          initialPrompt: 'Please analyze this image and suggest edits or improvements.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.assets[_currentIndex].title ?? 'Photo View',
          style: const TextStyle(fontSize: 14, color: Colors.white70),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_alt),
            onPressed: _saveCurrentImage,
            tooltip: 'Save copy',
          ),
          PopupMenuButton<String>(
            color: Colors.black87,
            onSelected: (value) {
              if (value == 'save_copy') {
                _saveCurrentImage();
              } else if (value == 'save_gallery') {
                _saveCurrentImage(saveOriginal: true);
              } else if (value == 'open_chat') {
                _openChatWithPhoto();
              } else if (value == 'reset') {
                _resetEdits();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'save_copy',
                child: Text('Save Copy'),
              ),
              PopupMenuItem(
                value: 'save_gallery',
                child: Text('Save to Gallery'),
              ),
              PopupMenuItem(
                value: 'open_chat',
                child: Text('Share to AI Chat'),
              ),
              PopupMenuItem(
                value: 'reset',
                child: Text('Reset Edit'),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: _runAIEnhance,
            tooltip: 'AI enhancer',
          ),
        ],
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.assets.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
                _aiResult = '';
              });
            },
            itemBuilder: (context, index) {
              final AssetEntity asset = widget.assets[index];

              return Center(
                child: InteractiveViewer(
                  clipBehavior: Clip.none,
                  maxScale: 5.0,
                  child: Transform.scale(
                    scaleX: _flipHorizontal ? -1 : 1,
                    scaleY: _flipVertical ? -1 : 1,
                    child: Transform.rotate(
                      angle: _rotation,
                      child: AssetEntityImage(
                        asset,
                        isOriginal: true,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _toolButton(
                    icon: Icons.rotate_left,
                    onTap: () => setState(() => _rotation -= 0.5),
                  ),
                  _toolButton(
                    icon: Icons.rotate_right,
                    onTap: () => setState(() => _rotation += 0.5),
                  ),
                  _toolButton(
                    icon: Icons.flip,
                    onTap: () => setState(() => _flipHorizontal = !_flipHorizontal),
                  ),
                  _toolButton(
                    icon: Icons.flip_to_front,
                    onTap: () => setState(() => _flipVertical = !_flipVertical),
                  ),
                  _toolButton(
                    icon: Icons.auto_fix_high,
                    onTap: _runAIEnhance,
                  ),
                ],
              ),
            ),
          ),
          if (_isProcessing)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      ),
    );
  }

  Widget _toolButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}