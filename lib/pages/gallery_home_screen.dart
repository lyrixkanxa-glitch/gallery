import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:gallery/pages/photo_details.dart';
import 'package:gallery/widgets/blury_background.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<AssetEntity> _allPhotos = [];
  List<AssetEntity> _displayedPhotos = [];
  bool _isLoading = true;
  String _errorMessage = '';

  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchLocalPhotos();
  }

  Future<void> _fetchLocalPhotos() async {
    try {
      final PermissionState permission = await PhotoManager.requestPermissionExtend();
      if (permission.isAuth) {
        List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(type: RequestType.image);
        if (albums.isNotEmpty) {
          List<AssetEntity> photos = await albums[0].getAssetListRange(start: 0, end: 300);
          setState(() {
            _allPhotos = photos;
            _displayedPhotos = photos;
            _isLoading = false;
          });
        }
      } else {
        setState(() => _errorMessage = 'Access Required');
        PhotoManager.openSetting();
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _filterPhotos(String query) {
    setState(() {
      if (query.isEmpty) {
        _displayedPhotos = _allPhotos;
      } else {
        _displayedPhotos = _allPhotos.where((photo) {
          return (photo.title ?? '').toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlurGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.transparent,
              expandedHeight: 140.0,
              floating: true,
              pinned: true,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                centerTitle: true,
                titlePadding: const EdgeInsets.only(bottom: 16),
                title: _isSearching
                    ? _buildGlassSearchBar()
                    : Image.asset(
                        'assets/logo.png',
                        height: 36,
                        fit: BoxFit.contain,
                      ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: _buildCircleActionButton(
                    icon: _isSearching ? Icons.close : Icons.search,
                    onTap: () {
                      setState(() {
                        if (_isSearching) {
                          _isSearching = false;
                          _searchController.clear();
                          _displayedPhotos = _allPhotos;
                        } else {
                          _isSearching = true;
                        }
                      });
                    },
                  ),
                ),
              ],
            ),
            _buildSliverGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassSearchBar() {
    return Container(
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 40),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        textAlign: TextAlign.center,
        decoration: const InputDecoration(
          hintText: 'FIND...',
          border: InputBorder.none,
          hintStyle: TextStyle(color: Colors.white38, fontSize: 12, letterSpacing: 1),
        ),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        onChanged: _filterPhotos,
      ),
    );
  }

  Widget _buildCircleActionButton({required IconData icon, required VoidCallback onTap}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildSliverGrid() {
    if (_isLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.8,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final asset = _displayedPhotos[index];
            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PhotoDetailScreen(assets: _displayedPhotos, initialIndex: index),
                ),
              ),
              child: Hero(
                tag: asset.id,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AssetEntityImage(
                          asset,
                          isOriginal: false,
                          thumbnailSize: const ThumbnailSize.square(500),
                          fit: BoxFit.cover,
                        ),
                        _buildGlassInfoOverlay(asset.title ?? 'PHOTO'),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
          childCount: _displayedPhotos.length,
        ),
      ),
    );
  }

  Widget _buildGlassInfoOverlay(String title) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.4),
                ],
              ),
            ),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
