import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class FileDropZone extends StatefulWidget {
  final String? selectedFilePath;
  final ValueChanged<String> onFileSelected;

  const FileDropZone({
    super.key,
    required this.selectedFilePath,
    required this.onFileSelected,
  });

  @override
  State<FileDropZone> createState() => _FileDropZoneState();
}

class _FileDropZoneState extends State<FileDropZone>
    with SingleTickerProviderStateMixin {
  bool _isDragging = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.03)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );
    if (result != null && result.files.single.path != null) {
      widget.onFileSelected(result.files.single.path!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasFile = widget.selectedFilePath != null;

    return DropTarget(
      onDragDone: (detail) {
        final path = detail.files.first.path;
        widget.onFileSelected(path);
        setState(() => _isDragging = false);
      },
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      child: GestureDetector(
        onTap: _pickFile,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: double.infinity,
            height: 220,
            decoration: BoxDecoration(
              color: _isDragging
                  ? const Color(0xFF1E2A3A)
                  : hasFile
                      ? const Color(0xFF1A2332)
                      : const Color(0xFF13191F),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isDragging
                    ? const Color(0xFF4F8EF7)
                    : hasFile
                        ? const Color(0xFF4F8EF7).withOpacity(0.5)
                        : const Color(0xFF2A3340),
                width: _isDragging ? 2.0 : 1.5,
              ),
            ),
            child: hasFile ? _buildFileInfo() : _buildEmpty(),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScaleTransition(
          scale: _pulseAnim,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF4F8EF7).withOpacity(0.12),
            ),
            child: const Icon(
              Icons.video_file_outlined,
              color: Color(0xFF4F8EF7),
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Drop a video file here',
          style: TextStyle(
            color: Color(0xFFE2E8F0),
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'or click to browse',
          style: TextStyle(
            color: const Color(0xFFE2E8F0).withOpacity(0.4),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF2A3340)),
          ),
          child: Text(
            'MP4 · MKV · MOV · AVI · WebM · GIF',
            style: TextStyle(
              color: const Color(0xFFE2E8F0).withOpacity(0.3),
              fontSize: 11,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFileInfo() {
    final file = File(widget.selectedFilePath!);
    final name = file.uri.pathSegments.last;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF4ADE80),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'File selected',
                style: TextStyle(
                  color: const Color(0xFF4ADE80).withOpacity(0.9),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1117),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.movie_outlined,
                    color: Color(0xFF4F8EF7), size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      color: Color(0xFFE2E8F0),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _pickFile,
            child: Text(
              'Choose a different file',
              style: TextStyle(
                color: const Color(0xFF4F8EF7).withOpacity(0.8),
                fontSize: 12,
                decoration: TextDecoration.underline,
                decorationColor: const Color(0xFF4F8EF7).withOpacity(0.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
