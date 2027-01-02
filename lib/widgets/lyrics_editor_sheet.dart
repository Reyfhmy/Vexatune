import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/lyric_model.dart';
import '../models/track_model.dart';
import '../services/app_state.dart';
import '../services/lrc_parser.dart';

String formatLrcTimestamp(Duration d) {
  final totalMs = d.inMilliseconds.clamp(0, 359999999);
  final minutes = totalMs ~/ 60000;
  final seconds = (totalMs % 60000) ~/ 1000;
  final centis = (totalMs % 1000) ~/ 10;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.${centis.toString().padLeft(2, '0')}';
}

/// Full-screen Musicolet-inspired Lyrics Editor with Simple (plain text / raw LRC)
/// and Synced (manual stopwatch timestamping) tabs. Saves directly to a sidecar .lrc
/// file in the same folder as the music when permitted, with persistent app fallback.
Future<void> showLyricsEditorScreen(BuildContext context, Track track) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _LyricsEditorScreen(track: track),
    ),
  );
}

class _EditableLyricLine {
  Duration? timestamp;
  String text;
  _EditableLyricLine({this.timestamp, required this.text});
}

class _LyricsEditorScreen extends StatefulWidget {
  final Track track;
  const _LyricsEditorScreen({required this.track});

  @override
  State<_LyricsEditorScreen> createState() => _LyricsEditorScreenState();
}

class _LyricsEditorScreenState extends State<_LyricsEditorScreen> {
  int _mode = 0; // 0 = Simple, 1 = Synced
  late final TextEditingController _textCtrl;
  List<_EditableLyricLine> _lines = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final doc = context.read<AppState>().currentLyrics;
    final raw = doc.lines
        .map((l) => l.timestamp != null
            ? '[${formatLrcTimestamp(l.timestamp!)}]${l.text}'
            : l.text)
        .join('\n');
    _textCtrl = TextEditingController(text: raw);
    _syncTextToLines();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _syncTextToLines() {
    final parsed = LrcParser.parse(_textCtrl.text);
    _lines = parsed.lines
        .map((l) => _EditableLyricLine(timestamp: l.timestamp, text: l.text))
        .toList();
    if (_lines.isEmpty && _textCtrl.text.trim().isNotEmpty) {
      _lines = _textCtrl.text
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .map((s) => _EditableLyricLine(text: s))
          .toList();
    }
  }

  void _syncLinesToText() {
    _textCtrl.text = _lines
        .map((l) => l.timestamp != null
            ? '[${formatLrcTimestamp(l.timestamp!)}]${l.text}'
            : l.text)
        .join('\n');
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      setState(() {
        _textCtrl.text = data.text!;
        _syncTextToLines();
      });
    }
  }

  Future<void> _saveAndClose() async {
    if (_saving) return;
    setState(() => _saving = true);
    if (_mode == 1) {
      _syncLinesToText();
    }
    final appState = context.read<AppState>();
    await appState.saveLyricsWithSidecarFile(_textCtrl.text);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = appState.themeSettings;
    final textColor = theme.textColor;
    final accent = appState.effectiveAccent;
    final handler = appState.audioHandler;

    return Scaffold(
      backgroundColor: theme.primaryColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: Close | Simple / Synced toggle | Save checkmark
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: textColor.withOpacity(0.10),
                      foregroundColor: textColor,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: textColor.withOpacity(0.24)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ModeTab(
                              label: 'Simple',
                              selected: _mode == 0,
                              accent: accent,
                              textColor: textColor,
                              onTap: () {
                                if (_mode == 1) _syncLinesToText();
                                setState(() => _mode = 0);
                              },
                            ),
                          ),
                          Expanded(
                            child: _ModeTab(
                              label: 'Synced',
                              selected: _mode == 1,
                              accent: accent,
                              textColor: textColor,
                              onTap: () {
                                if (_mode == 0) _syncTextToLines();
                                setState(() => _mode = 1);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: accent.computeLuminance() > 0.5
                          ? Colors.black
                          : Colors.white,
                    ),
                    onPressed: _saving ? null : _saveAndClose,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                  ),
                ],
              ),
            ),

            // Editor content
            Expanded(
              child: _mode == 0
                  ? _buildSimpleEditor(textColor, accent)
                  : _buildSyncedStudio(textColor, accent, appState, handler),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleEditor(Color textColor, Color accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: textColor.withOpacity(0.28)),
              ),
              child: TextField(
                controller: _textCtrl,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  labelText: 'Lyrics (.lrc or plain text)',
                  labelStyle: TextStyle(color: textColor.withOpacity(0.55)),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  hintText:
                      '[00:12.50]Paste synced LRC or plain lyrics here...',
                  hintStyle: TextStyle(color: textColor.withOpacity(0.35)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _pasteFromClipboard,
                icon: Icon(Icons.content_paste_rounded, color: accent, size: 18),
                label: Text('Paste', style: TextStyle(color: textColor)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: textColor.withOpacity(0.24)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _textCtrl.clear();
                    _lines = [];
                  });
                },
                icon: Icon(
                  Icons.clear_all_rounded,
                  color: textColor.withOpacity(0.75),
                  size: 18,
                ),
                label: Text('Clear', style: TextStyle(color: textColor)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: textColor.withOpacity(0.24)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSyncedStudio(
    Color textColor,
    Color accent,
    AppState appState,
    dynamic handler,
  ) {
    return Column(
      children: [
        Expanded(
          child: _lines.isEmpty
              ? Center(
                  child: Text(
                    'Switch to Simple tab and paste lyrics first.',
                    style: TextStyle(color: textColor.withOpacity(0.6)),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                  itemCount: _lines.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final line = _lines[idx];
                    final tsText = line.timestamp != null
                        ? formatLrcTimestamp(line.timestamp!)
                        : '--:--.--';
                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: line.timestamp != null
                              ? accent.withOpacity(0.35)
                              : textColor.withOpacity(0.18),
                        ),
                        color: textColor.withOpacity(0.04),
                      ),
                      child: Row(
                        children: [
                          // Stopwatch stamp button (sets current playback time!)
                          InkWell(
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(12),
                            ),
                            onTap: () {
                              setState(() {
                                line.timestamp = handler.position as Duration;
                              });
                            },
                            child: Container(
                              width: 86,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border(
                                  right: BorderSide(
                                    color: textColor.withOpacity(0.16),
                                  ),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.timer_outlined,
                                    size: 18,
                                    color: line.timestamp != null
                                        ? accent
                                        : textColor.withOpacity(0.6),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tsText,
                                    style: TextStyle(
                                      color: line.timestamp != null
                                          ? textColor
                                          : textColor.withOpacity(0.5),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Text(
                                line.text,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Preview from line timestamp',
                            icon: Icon(
                              Icons.play_arrow_rounded,
                              color: textColor.withOpacity(0.75),
                            ),
                            onPressed: line.timestamp == null
                                ? null
                                : () {
                                    handler.seek(line.timestamp!);
                                    if (!appState.isPlaying) handler.play();
                                  },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Bottom live playback sync bar with mm:ss.xx stopwatch clock
        Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: textColor.withOpacity(0.14))),
          ),
          child: StreamBuilder<Duration>(
            stream: handler.highFrequencyPositionStream as Stream<Duration>,
            initialData: handler.position as Duration,
            builder: (context, snap) {
              final pos = snap.data ?? Duration.zero;
              final dur = (handler.duration as Duration?) ?? widget.track.duration;
              final maxMs =
                  dur.inMilliseconds > 0 ? dur.inMilliseconds.toDouble() : 1.0;
              final valMs =
                  pos.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Slider(
                    min: 0,
                    max: maxMs,
                    value: valMs,
                    onChanged: (v) =>
                        handler.seek(Duration(milliseconds: v.round())),
                  ),
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: () {
                          if (appState.isPlaying) {
                            handler.pause();
                          } else {
                            handler.play();
                          }
                        },
                        icon: Icon(
                          appState.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.outlined(
                        onPressed: () => handler.rewindBackward10(),
                        icon: Icon(Icons.fast_rewind_rounded, color: textColor),
                      ),
                      const SizedBox(width: 6),
                      IconButton.outlined(
                        onPressed: () => handler.skipForward10(),
                        icon: Icon(Icons.fast_forward_rounded, color: textColor),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.timer_outlined, size: 18, color: accent),
                      const SizedBox(width: 6),
                      Text(
                        formatLrcTimestamp(pos),
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final Color textColor;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.accent,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: selected ? Border.all(color: accent, width: 1.4) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? accent : textColor.withOpacity(0.75),
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}
