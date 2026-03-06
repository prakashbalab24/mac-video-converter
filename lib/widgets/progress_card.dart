import 'package:flutter/material.dart';

import '../services/ffmpeg_service.dart';

class ProgressCard extends StatefulWidget {
  final List<ConversionProgress> events;
  final bool isConverting;

  const ProgressCard({
    super.key,
    required this.events,
    required this.isConverting,
  });

  @override
  State<ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<ProgressCard>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant ProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.events.length != oldWidget.events.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.events.isEmpty) return const SizedBox.shrink();

    final lastEvent = widget.events.last;
    final percent = lastEvent.percent;
    final isDone = lastEvent.isDone;
    final hasError = lastEvent.hasError;

    Color accentColor = const Color(0xFF4F8EF7);
    if (isDone) accentColor = const Color(0xFF4ADE80);
    if (hasError) accentColor = const Color(0xFFF87171);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: const Color(0xFF13191F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withOpacity(0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Row(
              children: [
                _StatusIcon(
                  isDone: isDone,
                  hasError: hasError,
                  isConverting: widget.isConverting,
                  accentColor: accentColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isDone
                        ? 'Conversion Complete'
                        : hasError
                            ? 'Conversion Failed'
                            : 'Converting…',
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  isDone ? '100%' : '${(percent * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: accentColor.withOpacity(0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: percent),
                duration: const Duration(milliseconds: 400),
                builder: (_, value, __) => LinearProgressIndicator(
                  value: value,
                  backgroundColor: const Color(0xFF1E2A3A),
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  minHeight: 6,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Log output
          Container(
            height: 110,
            margin: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1117),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListView.builder(
              controller: _scrollController,
              itemCount: widget.events.length,
              itemBuilder: (context, i) {
                final e = widget.events[i];
                if (e.logLine.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    e.logLine,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10.5,
                      color: e.isDone
                          ? const Color(0xFF4ADE80)
                          : e.hasError
                              ? const Color(0xFFF87171)
                              : const Color(0xFF8899AA),
                      height: 1.6,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final bool isDone;
  final bool hasError;
  final bool isConverting;
  final Color accentColor;

  const _StatusIcon({
    required this.isDone,
    required this.hasError,
    required this.isConverting,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    if (isDone) {
      return Icon(Icons.check_circle_rounded, color: accentColor, size: 18);
    }
    if (hasError) {
      return Icon(Icons.error_rounded, color: accentColor, size: 18);
    }
    return SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(accentColor),
      ),
    );
  }
}
