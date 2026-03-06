import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../models/conversion_options.dart';
import '../services/ffmpeg_service.dart';
import '../widgets/file_drop_zone.dart';
import '../widgets/format_selector.dart';
import '../widgets/progress_card.dart';
import '../widgets/quality_selector.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _inputPath;
  MediaInfo? _mediaInfo;
  bool _probingFile = false;

  OutputFormat _format = OutputFormat.mp4;
  VideoQuality _quality = VideoQuality.medium;

  final List<ConversionProgress> _progressEvents = [];
  bool _isConverting = false;
  StreamSubscription<ConversionProgress>? _conversionSub;

  String? _outputPath;

  @override
  void initState() {
    super.initState();
    // Extract FFmpeg binary in background on startup
    FfmpegService.instance.extractFfmpeg();
  }

  @override
  void dispose() {
    _conversionSub?.cancel();
    super.dispose();
  }

  Future<void> _onFileSelected(String path) async {
    setState(() {
      _inputPath = path;
      _mediaInfo = null;
      _probingFile = true;
      _progressEvents.clear();
      _outputPath = _buildOutputPath(path, _format);
    });
    try {
      final info = await FfmpegService.instance.getMediaInfo(path);
      setState(() {
        _mediaInfo = info;
        _probingFile = false;
      });
    } catch (_) {
      setState(() => _probingFile = false);
    }
  }

  String _buildOutputPath(String inputPath, OutputFormat format) {
    final dir = p.dirname(inputPath);
    final base = p.basenameWithoutExtension(inputPath);
    return p.join(dir, '${base}_converted.${format.extension}');
  }

  void _onFormatChanged(OutputFormat fmt) {
    setState(() {
      _format = fmt;
      if (_inputPath != null) {
        _outputPath = _buildOutputPath(_inputPath!, fmt);
      }
    });
  }

  Future<void> _startConversion() async {
    if (_inputPath == null || _isConverting) return;

    final outputPath = _outputPath ?? _buildOutputPath(_inputPath!, _format);
    final options = ConversionOptions(format: _format, quality: _quality);

    setState(() {
      _isConverting = true;
      _progressEvents.clear();
    });

    final stream = FfmpegService.instance.convert(
      inputPath: _inputPath!,
      outputPath: outputPath,
      options: options,
      totalDuration: _mediaInfo?.duration,
    );

    _conversionSub = stream.listen(
      (event) {
        setState(() => _progressEvents.add(event));
      },
      onDone: () {
        setState(() => _isConverting = false);
      },
      onError: (e) {
        setState(() {
          _isConverting = false;
          _progressEvents.add(ConversionProgress(
            percent: 0.0,
            currentTime: '',
            logLine: 'Stream error: $e',
            hasError: true,
            errorMessage: e.toString(),
          ));
        });
      },
    );
  }

  void _cancelConversion() {
    FfmpegService.instance.cancelConversion();
    _conversionSub?.cancel();
    setState(() {
      _isConverting = false;
      _progressEvents.add(const ConversionProgress(
        percent: 0.0,
        currentTime: '',
        logLine: 'Conversion cancelled by user.',
        hasError: true,
        errorMessage: 'Cancelled',
      ));
    });
  }

  void _openOutputFolder() {
    if (_outputPath == null) return;
    final dir = p.dirname(_outputPath!);
    Process.run('open', [dir]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Column(
        children: [
          _buildTitleBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FileDropZone(
                      selectedFilePath: _inputPath,
                      onFileSelected: _onFileSelected,
                    ),
                    if (_inputPath != null) ...[
                      const SizedBox(height: 16),
                      _buildVideoInfoCard(),
                    ],
                    const SizedBox(height: 20),
                    _buildOptionsSection(),
                    const SizedBox(height: 16),
                    _buildOutputPathRow(),
                    const SizedBox(height: 24),
                    _buildActionRow(),
                    if (_progressEvents.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      ProgressCard(
                        events: _progressEvents,
                        isConverting: _isConverting,
                      ),
                    ],
                    if (_progressEvents.isNotEmpty &&
                        _progressEvents.last.isDone) ...[
                      const SizedBox(height: 14),
                      _buildDoneActions(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleBar() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        children: [
          const SizedBox(width: 68), // space for macOS traffic lights
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF4F8EF7),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Video Converter',
                style: TextStyle(
                  color: Color(0xFFE2E8F0),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            'v1.0',
            style: TextStyle(
              color: const Color(0xFFE2E8F0).withOpacity(0.2),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoInfoCard() {
    if (_probingFile) {
      return Container(
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFF13191F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF2A3340)),
        ),
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF4F8EF7),
            ),
          ),
        ),
      );
    }

    final info = _mediaInfo;
    if (info == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF13191F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2A3340)),
      ),
      child: Row(
        children: [
          if (info.duration != null)
            _InfoChip(
              icon: Icons.timer_outlined,
              value: _formatDuration(info.duration!),
              label: 'Duration',
            ),
          if (info.resolution != null) ...[
            const SizedBox(width: 16),
            _InfoChip(
              icon: Icons.aspect_ratio_rounded,
              value: info.resolution!,
              label: 'Resolution',
            ),
          ],
          if (info.codec != null) ...[
            const SizedBox(width: 16),
            _InfoChip(
              icon: Icons.code_rounded,
              value: info.codec!,
              label: 'Codec',
            ),
          ],
          if (info.fileSizeBytes != null) ...[
            const SizedBox(width: 16),
            _InfoChip(
              icon: Icons.storage_rounded,
              value: info.fileSizeBytes!.asSizeString,
              label: 'Size',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionsSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF13191F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A3340)),
      ),
      child: Column(
        children: [
          FormatSelector(
            selected: _format,
            onChanged: _onFormatChanged,
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFF1E2A3A), height: 1),
          const SizedBox(height: 14),
          QualitySelector(
            selected: _quality,
            onChanged: (q) => setState(() => _quality = q),
          ),
        ],
      ),
    );
  }

  Widget _buildOutputPathRow() {
    if (_outputPath == null) return const SizedBox.shrink();
    return Row(
      children: [
        const Icon(Icons.folder_open_outlined,
            color: Color(0xFF4F8EF7), size: 16),
        const SizedBox(width: 8),
        Text(
          'Output: ',
          style: TextStyle(
            color: const Color(0xFFE2E8F0).withOpacity(0.4),
            fontSize: 12,
          ),
        ),
        Expanded(
          child: Text(
            _outputPath!,
            style: TextStyle(
              color: const Color(0xFFE2E8F0).withOpacity(0.7),
              fontSize: 12,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildActionRow() {
    final canConvert = _inputPath != null && !_isConverting;

    return Row(
      children: [
        if (_isConverting)
          Expanded(
            child: _ActionButton(
              label: 'Cancel',
              icon: Icons.stop_rounded,
              color: const Color(0xFFF87171),
              onTap: _cancelConversion,
            ),
          )
        else
          Expanded(
            child: _ActionButton(
              label: 'Convert',
              icon: Icons.play_arrow_rounded,
              color: canConvert
                  ? const Color(0xFF4F8EF7)
                  : const Color(0xFF2A3340),
              onTap: canConvert ? _startConversion : null,
              primary: true,
            ),
          ),
      ],
    );
  }

  Widget _buildDoneActions() {
    return Row(
      children: [
        _OutlineButton(
          label: 'Show in Finder',
          icon: Icons.folder_open_rounded,
          onTap: _openOutputFolder,
        ),
        const SizedBox(width: 10),
        _OutlineButton(
          label: 'Convert Another',
          icon: Icons.refresh_rounded,
          onTap: () => setState(() {
            _inputPath = null;
            _mediaInfo = null;
            _outputPath = null;
            _progressEvents.clear();
          }),
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _InfoChip({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFF4F8EF7), size: 14),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: const Color(0xFFE2E8F0).withOpacity(0.4),
                fontSize: 9,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool primary;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
    this.primary = false,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 50,
          decoration: BoxDecoration(
            color: widget.primary && widget.onTap != null
                ? widget.color.withOpacity(_hovered ? 1.0 : 0.88)
                : widget.color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.color.withOpacity(
                  widget.primary && widget.onTap != null ? 0.0 : 0.3),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                color: widget.primary && widget.onTap != null
                    ? Colors.white
                    : widget.color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.primary && widget.onTap != null
                      ? Colors.white
                      : widget.color,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _OutlineButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_OutlineButton> createState() => _OutlineButtonState();
}

class _OutlineButtonState extends State<_OutlineButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: _hovered ? const Color(0xFF1E2A3A) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF2A3340)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon,
                  color: const Color(0xFFE2E8F0).withOpacity(0.6), size: 16),
              const SizedBox(width: 7),
              Text(
                widget.label,
                style: TextStyle(
                  color: const Color(0xFFE2E8F0).withOpacity(0.6),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
