import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track_model.dart';
import '../services/app_state.dart';

/// In-app Tag / Metadata Editor modal bottom sheet.
Future<void> showMetadataEditorSheet(BuildContext context, Track track) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MetadataEditorSheet(track: track),
  );
}

class _MetadataEditorSheet extends StatefulWidget {
  final Track track;
  const _MetadataEditorSheet({required this.track});

  @override
  State<_MetadataEditorSheet> createState() => _MetadataEditorSheetState();
}

class _MetadataEditorSheetState extends State<_MetadataEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _artistCtrl;
  late final TextEditingController _albumCtrl;
  late final TextEditingController _yearCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.track.title);
    _artistCtrl = TextEditingController(text: widget.track.artist);
    _albumCtrl = TextEditingController(text: widget.track.album);
    _yearCtrl =
        TextEditingController(text: widget.track.year?.toString() ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _albumCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final theme = appState.themeSettings;
    final accent = appState.effectiveAccent;
    final textColor = theme.textColor;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: BoxDecoration(
          color: theme.isLight
              ? Colors.white
              : Color.lerp(theme.primaryColor, Colors.white, 0.08),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: textColor.withOpacity(0.12)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: textColor.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Edit Track Metadata',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.track.formatDetails,
                style: TextStyle(
                  color: textColor.withOpacity(0.58),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              _field('Title', _titleCtrl, textColor, accent),
              const SizedBox(height: 12),
              _field('Artist', _artistCtrl, textColor, accent),
              const SizedBox(height: 12),
              _field('Album', _albumCtrl, textColor, accent),
              const SizedBox(height: 12),
              _field(
                'Year',
                _yearCtrl,
                textColor,
                accent,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  final yearInt = int.tryParse(_yearCtrl.text.trim());
                  await appState.updateTrackMetadata(
                    widget.track,
                    title: _titleCtrl.text,
                    artist: _artistCtrl.text,
                    album: _albumCtrl.text,
                    year: yearInt,
                  );
                  if (mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.save_rounded),
                label: const Text('Save Metadata'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    Color textColor,
    Color accent, {
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: textColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: textColor.withOpacity(0.66)),
        filled: true,
        fillColor: textColor.withOpacity(0.06),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: textColor.withOpacity(0.12)),
        ),
      ),
    );
  }
}
