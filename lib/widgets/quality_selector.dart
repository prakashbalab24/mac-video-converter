import 'package:flutter/material.dart';

import '../models/conversion_options.dart';

class QualitySelector extends StatelessWidget {
  final VideoQuality selected;
  final ValueChanged<VideoQuality> onChanged;

  const QualitySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'QUALITY',
          style: TextStyle(
            color: const Color(0xFFE2E8F0).withOpacity(0.35),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF13191F),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF2A3340)),
            ),
            child: Row(
              children: VideoQuality.values
                  .map((q) => Expanded(
                        child: _QualitySegment(
                          quality: q,
                          isSelected: q == selected,
                          isFirst: q == VideoQuality.values.first,
                          isLast: q == VideoQuality.values.last,
                          onTap: () => onChanged(q),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _QualitySegment extends StatefulWidget {
  final VideoQuality quality;
  final bool isSelected;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  const _QualitySegment({
    required this.quality,
    required this.isSelected,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  @override
  State<_QualitySegment> createState() => _QualitySegmentState();
}

class _QualitySegmentState extends State<_QualitySegment> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.horizontal(
      left: widget.isFirst ? const Radius.circular(9) : Radius.zero,
      right: widget.isLast ? const Radius.circular(9) : Radius.zero,
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? const Color(0xFF4F8EF7).withOpacity(0.2)
                : _hovered
                    ? const Color(0xFF1E2A3A)
                    : Colors.transparent,
            borderRadius: radius,
            border: widget.isSelected
                ? Border.all(
                    color: const Color(0xFF4F8EF7).withOpacity(0.4),
                    width: 1,
                  )
                : null,
          ),
          child: Center(
            child: Text(
              _shortLabel(widget.quality),
              style: TextStyle(
                color: widget.isSelected
                    ? const Color(0xFF4F8EF7)
                    : const Color(0xFFE2E8F0).withOpacity(0.5),
                fontSize: 12,
                fontWeight:
                    widget.isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _shortLabel(VideoQuality q) {
    switch (q) {
      case VideoQuality.low:
        return '480p';
      case VideoQuality.medium:
        return '720p';
      case VideoQuality.high:
        return '1080p';
      case VideoQuality.original:
        return 'Original';
    }
  }
}
