import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:gallery/widgets/blury_background.dart';
import 'secure_storage_helper.dart';

class SecureMessengerScreen extends StatelessWidget {
  final List<File> hiddenPhotos;
  final VoidCallback onRefresh;
  final VoidCallback onToggleView;

  const SecureMessengerScreen({
    super.key,
    required this.hiddenPhotos,
    required this.onRefresh,
    required this.onToggleView,
  });

  @override
  Widget build(BuildContext context) {
    if (hiddenPhotos.isEmpty) {
      return BlurGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.forum_outlined, size: 80, color: Colors.white24),
                const SizedBox(height: 20),
                const Text(
                  'VAULT IS EMPTY',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 16, letterSpacing: 2, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),
                _buildModernButton(onToggleView, "GO TO GRID"),
              ],
            ),
          ),
        ),
      );
    }

    return BlurGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.transparent,
              floating: true,
              snap: true,
              elevation: 0,
              centerTitle: true,
              title: _buildGlassTitle(),
              actions: [
                IconButton(
                  icon: const Icon(Icons.grid_view_rounded, color: Colors.blueAccent),
                  onPressed: onToggleView,
                ),
                const SizedBox(width: 10),
              ],
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final File file = hiddenPhotos[index];
                  return _buildModernChatItem(context, file, index);
                },
                childCount: hiddenPhotos.length,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassTitle() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: const Text(
            'CHATS',
            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 3),
          ),
        ),
      ),
    );
  }

  Widget _buildModernChatItem(BuildContext context, File file, int index) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      child: GestureDetector(
        onLongPress: () => _showUnhideDialog(context, file),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.file(
                file,
                fit: BoxFit.fitWidth,
                width: MediaQuery.of(context).size.width,
              ),
            ),
            _buildMessageBadge(index),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBadge(int index) {
    return Positioned(
      top: 20,
      left: 20,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Text(
              'REF #${index + 1}',
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernButton(VoidCallback onTap, String label) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.blueAccent,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(color: Colors.blueAccent.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 6)),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
      ),
    );
  }

  void _showUnhideDialog(BuildContext context, File file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('UNHIDE ITEM?', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: const Text('Return this media to your public gallery.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              bool success = await SecureStorageHelper.unhidePhoto(file);
              if (success) onRefresh();
            },
            child: const Text('UNHIDE', style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }
}
