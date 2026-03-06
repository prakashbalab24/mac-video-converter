import 'package:flutter/material.dart';

import '../models/conversion_options.dart';

class FormatSelector extends StatelessWidget {
  final OutputFormat selected;
  final ValueChanged<OutputFormat> onChanged;

  const FormatSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'FORMAT',
          style: TextStyle(
            color: const Color(0xFFE2E8F0).withOpacity(0.35),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: OutputFormat.values
                  .map((fmt) => _FormatChip(
                        format: fmt,
                        isSelected: fmt == selected,
                        onTap: () => onChanged(fmt),
                      ))
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _FormatChip extends StatefulWidget {
  final OutputFormat format;
  final bool isSelected;
  final VoidCallback onTap;

  const _FormatChip({
    required this.format,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_FormatChip> createState() => _FormatChipState();
}

class _FormatChipState extends State<_FormatChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: widget.isSelected
                  ? const Color(0xFF4F8EF7)
                  : _hovered
                      ? const Color(0xFF1E2A3A)
                      : const Color(0xFF13191F),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: widget.isSelected
                    ? const Color(0xFF4F8EF7)
                    : const Color(0xFF2A3340),
              ),
            ),
            child: Text(
              widget.format.label,
              style: TextStyle(
                color: widget.isSelected
                    ? Colors.white
                    : const Color(0xFFE2E8F0).withOpacity(0.6),
                fontSize: 13,
                fontWeight:
                    widget.isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
