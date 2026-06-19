import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:gallery/secure_photoes/secure_photoes.dart';
import 'package:gallery/widgets/blury_background.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'secure_storage_helper.dart';

class SecureGalleryScreen extends StatefulWidget {
  const SecureGalleryScreen({super.key});

  @override
  State<SecureGalleryScreen> createState() => _SecureGalleryScreenState();
}

class _SecureGalleryScreenState extends State<SecureGalleryScreen> {
  bool _isUnlocked = false;
  String _enteredPin = '';
  final String _correctPin = '8888';

  List<File> _hiddenPhotos = [];
  bool _isLoading = true;
  bool _viewAsChat = true;

  bool _isSelectionMode = false;
  final Set<File> _selectedFiles = {};

  @override
  void initState() {
    super.initState();
    _loadHiddenPhotos();
  }

  Future<void> _loadHiddenPhotos() async {
    setState(() => _isLoading = true);
    final files = await SecureStorageHelper.getHiddenPhotos();
    setState(() {
      _hiddenPhotos = files;
      _isLoading = false;
      _isSelectionMode = false;
      _selectedFiles.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isUnlocked) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: BlurGradientBackground(
          child: _buildGlassPinPad(),
        ),
      );
    }

    if (_viewAsChat) {
      return SecureMessengerScreen(
        hiddenPhotos: _hiddenPhotos,
        onRefresh: _loadHiddenPhotos,
        onToggleView: () => setState(() => _viewAsChat = false),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: BlurGradientBackground(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.transparent,
              floating: true,
              pinned: true,
              elevation: 0,
              centerTitle: true,
              title: Text(
                _isSelectionMode ? '${_selectedFiles.length} SELECTED' : 'VAULT',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 3, fontSize: 16),
              ),
              leading: _isSelectionMode
                  ? IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => setState(() {
                        _isSelectionMode = false;
                        _selectedFiles.clear();
                      }),
                    )
                  : null,
              actions: [
                if (_isSelectionMode)
                  IconButton(
                    icon: const Icon(Icons.visibility_outlined, color: Colors.blueAccent),
                    onPressed: _selectedFiles.isEmpty ? null : () => _showMultiUnhideDialog(),
                  )
                else ...[
                  IconButton(
                    icon: const Icon(Icons.forum_rounded, color: Colors.blueAccent),
                    onPressed: () => setState(() => _viewAsChat = true),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_photo_alternate_rounded, color: Colors.white),
                    onPressed: () async {
                      final bool? needsRefresh = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ImportPhotoScreen()),
                      );
                      if (needsRefresh == true) _loadHiddenPhotos();
                    },
                  ),
                  const SizedBox(width: 8),
                ]
              ],
            ),
            _buildSliverSecureGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassPinPad() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildGlassIconHeader(),
          const SizedBox(height: 40),
          _buildPinDots(),
          const SizedBox(height: 50),
          _buildGlassKeypad(),
        ],
      ),
    );
  }

  Widget _buildGlassIconHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: const Icon(Icons.lock_person_rounded, size: 50, color: Colors.blueAccent),
    );
  }

  Widget _buildPinDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        bool active = index < _enteredPin.length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? Colors.blueAccent : Colors.white.withValues(alpha: 0.1),
            boxShadow: active ? [BoxShadow(color: Colors.blueAccent.withValues(alpha: 0.6), blurRadius: 12, spreadRadius: 1)] : [],
          ),
        );
      }),
    );
  }

  Widget _buildGlassKeypad() {
    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.symmetric(horizontal: 40),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
        ),
        itemCount: 9,
        itemBuilder: (context, index) {
          String num = (index + 1).toString();
          return GestureDetector(
            onTap: () {
              if (_enteredPin.length < 4) {
                setState(() => _enteredPin += num);
                if (_enteredPin == _correctPin) {
                  setState(() => _isUnlocked = true);
                } else if (_enteredPin.length == 4) {
                  _onAccessDenied();
                }
              }
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white10),
              ),
              alignment: Alignment.center,
              child: Text(num, style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w300)),
            ),
          );
        },
      ),
    );
  }

  void _onAccessDenied() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ACCESS DENIED'), backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating),
    );
    setState(() => _enteredPin = '');
  }

  Widget _buildSliverSecureGrid() {
    if (_isLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final File file = _hiddenPhotos[index];
            final isSelected = _selectedFiles.contains(file);
            return GestureDetector(
              onTap: () {
                if (_isSelectionMode) {
                  setState(() {
                    isSelected ? _selectedFiles.remove(file) : _selectedFiles.add(file);
                    if (_selectedFiles.isEmpty) _isSelectionMode = false;
                  });
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => SecurePhotoDetailScreen(secureFiles: _hiddenPhotos, initialIndex: index)),
                  ).then((value) { if (value == true) _loadHiddenPhotos(); });
                }
              },
              onLongPress: () => setState(() {
                _isSelectionMode = true;
                _selectedFiles.add(file);
              }),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected ? Border.all(color: Colors.blueAccent, width: 2) : null,
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(file, fit: BoxFit.cover),
                      if (isSelected)
                        Container(
                          color: Colors.blueAccent.withValues(alpha: 0.3),
                          child: const Icon(Icons.check_circle, color: Colors.white, size: 28),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
          childCount: _hiddenPhotos.length,
        ),
      ),
    );
  }

  void _showMultiUnhideDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('UNHIDE ${_selectedFiles.length} ITEMS?', style: const TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isLoading = true);
              for (var file in _selectedFiles) await SecureStorageHelper.unhidePhoto(file);
              _loadHiddenPhotos();
            },
            child: const Text('UNHIDE ALL', style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }
}

class ImportPhotoScreen extends StatefulWidget {
  const ImportPhotoScreen({super.key});
  @override
  State<ImportPhotoScreen> createState() => _ImportPhotoScreenState();
}

class _ImportPhotoScreenState extends State<ImportPhotoScreen> {
  List<AssetEntity> _publicPhotos = [];
  bool _loading = true;
  final Set<AssetEntity> _selectedAssets = {};

  @override
  void initState() {
    super.initState();
    _loadPublicPhotos();
  }

  Future<void> _loadPublicPhotos() async {
    final PermissionState permission = await PhotoManager.requestPermissionExtend();
    if (permission.isAuth) {
      List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(type: RequestType.image);
      if (albums.isNotEmpty) {
        List<AssetEntity> photos = await albums[0].getAssetListRange(start: 0, end: 100);
        setState(() {
          _publicPhotos = photos;
          _loading = false;
        });
        return;
      }
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return BlurGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_selectedAssets.isEmpty ? 'SELECT PHOTOS' : '${_selectedAssets.length} SELECTED', style: const TextStyle(color: Colors.white, letterSpacing: 2, fontWeight: FontWeight.bold, fontSize: 16)),
          backgroundColor: Colors.transparent,
          actions: [
            if (_selectedAssets.isNotEmpty)
              IconButton(icon: const Icon(Icons.lock_rounded, color: Colors.blueAccent), onPressed: _hideSelectedPhotos)
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
            : GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12),
                itemCount: _publicPhotos.length,
                itemBuilder: (context, index) {
                  final asset = _publicPhotos[index];
                  final isSelected = _selectedAssets.contains(asset);
                  return GestureDetector(
                    onTap: () => setState(() => isSelected ? _selectedAssets.remove(asset) : _selectedAssets.add(asset)),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: isSelected ? Border.all(color: Colors.blueAccent, width: 2) : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            AssetEntityImage(asset, isOriginal: false, thumbnailSize: const ThumbnailSize.square(300), fit: BoxFit.cover),
                            if (isSelected)
                              Container(
                                color: Colors.blueAccent.withValues(alpha: 0.3),
                                child: const Icon(Icons.check_circle, color: Colors.white, size: 30),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _hideSelectedPhotos() async {
    final navigator = Navigator.of(context);
    showDialog(context: context, barrierDismissible: false, builder: (context) => const Center(child: CircularProgressIndicator()));
    try {
      for (var asset in _selectedAssets) await SecureStorageHelper.hidePhoto(asset);
      if (mounted) {
        navigator.pop(); // Pop loading
        navigator.pop(true); // Pop screen
      }
    } catch (e) {
      if (mounted) navigator.pop();
    }
  }
}

class SecurePhotoDetailScreen extends StatefulWidget {
  final List<File> secureFiles;
  final int initialIndex;
  const SecurePhotoDetailScreen({super.key, required this.secureFiles, required this.initialIndex});
  @override
  State<SecurePhotoDetailScreen> createState() => _SecurePhotoDetailScreenState();
}

class _SecurePhotoDetailScreenState extends State<SecurePhotoDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;
  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }
  @override
  Widget build(BuildContext context) {
    return BlurGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('FILE ${_currentIndex + 1}', style: const TextStyle(fontSize: 15, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(icon: const Icon(Icons.visibility_outlined, color: Colors.blueAccent), onPressed: () => _showUnhideDialog()),
          ],
        ),
        body: PageView.builder(
          controller: _pageController,
          itemCount: widget.secureFiles.length,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (context, index) => Center(
            child: InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.file(widget.secureFiles[index]),
              ),
            ),
          ),
        ),
      ),
    );
  }
  void _showUnhideDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Unhide Photo?', style: TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              navigator.pop();
              await SecureStorageHelper.unhidePhoto(widget.secureFiles[_currentIndex]);
              if (mounted) navigator.pop(true);
            },
            child: const Text('Unhide', style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }
}
