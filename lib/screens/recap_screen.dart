import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/track_model.dart';
import '../services/app_state.dart';
import '../widgets/vexatune_surface.dart';

class _RecapPalette {
  final String name;
  final Color bg;
  final Color accent;
  final Color text;
  final Color badgeText;

  const _RecapPalette({
    required this.name,
    required this.bg,
    required this.accent,
    required this.text,
    required this.badgeText,
  });
}

const List<_RecapPalette> _kRecapPalettes = [
  _RecapPalette(
    name: 'Emerald',
    bg: Color(0xFF062313),
    accent: Color(0xFF5AF298),
    text: Color(0xFFD9FFE8),
    badgeText: Color(0xFF041A0E),
  ),
  _RecapPalette(
    name: 'Mint Light',
    bg: Color(0xFF66F4A3),
    accent: Color(0xFF062814),
    text: Color(0xFF062814),
    badgeText: Color(0xFF66F4A3),
  ),
  _RecapPalette(
    name: 'Gold Sand',
    bg: Color(0xFFC2A75A),
    accent: Color(0xFF2B220B),
    text: Color(0xFF221A07),
    badgeText: Color(0xFFF3E2A6),
  ),
  _RecapPalette(
    name: 'Obsidian Gold',
    bg: Color(0xFF1F1C14),
    accent: Color(0xFFFACC15),
    text: Color(0xFFFFF8DC),
    badgeText: Color(0xFF1B1606),
  ),
  _RecapPalette(
    name: 'Rose Blush',
    bg: Color(0xFFFBD5DF),
    accent: Color(0xFF881337),
    text: Color(0xFF4C0519),
    badgeText: Color(0xFFFFE4EC),
  ),
  _RecapPalette(
    name: 'Crimson',
    bg: Color(0xFF5E0B26),
    accent: Color(0xFFFFB4C8),
    text: Color(0xFFFFEBF0),
    badgeText: Color(0xFF3E0418),
  ),
  _RecapPalette(
    name: 'Sky Ice',
    bg: Color(0xFFD6ECFF),
    accent: Color(0xFF0C4A6E),
    text: Color(0xFF082F49),
    badgeText: Color(0xFFE0F2FE),
  ),
  _RecapPalette(
    name: 'Deep Ocean',
    bg: Color(0xFF0B3552),
    accent: Color(0xFF7DD3FC),
    text: Color(0xFFE0F2FE),
    badgeText: Color(0xFF062336),
  ),
  _RecapPalette(
    name: 'Teal Dark',
    bg: Color(0xFF0A3A3A),
    accent: Color(0xFF5EEAD4),
    text: Color(0xFFE6FFFA),
    badgeText: Color(0xFF042626),
  ),
  _RecapPalette(
    name: 'Lime Dark',
    bg: Color(0xFF181C12),
    accent: Color(0xFFA3E635),
    text: Color(0xFFECFCCB),
    badgeText: Color(0xFF142105),
  ),
  _RecapPalette(
    name: 'Amber Night',
    bg: Color(0xFF1D1712),
    accent: Color(0xFFFB923C),
    text: Color(0xFFFFEDD5),
    badgeText: Color(0xFF231002),
  ),
  _RecapPalette(
    name: 'Electric Blue',
    bg: Color(0xFF0F172A),
    accent: Color(0xFF38BDF8),
    text: Color(0xFFE0F2FE),
    badgeText: Color(0xFF061626),
  ),
  _RecapPalette(
    name: 'Violet Dark',
    bg: Color(0xFF1C1628),
    accent: Color(0xFFD8B4FE),
    text: Color(0xFFF3E8FF),
    badgeText: Color(0xFF240F3D),
  ),
  _RecapPalette(
    name: 'Pure Dark',
    bg: Color(0xFF111317),
    accent: Color(0xFFFFFFFF),
    text: Color(0xFFFFFFFF),
    badgeText: Color(0xFF111317),
  ),
  _RecapPalette(
    name: 'Pure Light',
    bg: Color(0xFFFFFFFF),
    accent: Color(0xFF111317),
    text: Color(0xFF111317),
    badgeText: Color(0xFFFFFFFF),
  ),
];

/// Shareable offline Listening Recap screen (inspired by Musicolet Recap):
/// - Swipeable Top Songs card & Top Artists card with percentage share bars
/// - Selectable song count (5 / 10) & artist pill count (0–5)
/// - 15 curated light & dark color palettes
/// - Save PNG image (Pictures/Vexatune) or export CSV, and native Share sheet
class RecapScreen extends StatefulWidget {
  final String periodLabel;
  final int? sinceMs;

  const RecapScreen({
    super.key,
    required this.periodLabel,
    this.sinceMs,
  });

  @override
  State<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends State<RecapScreen> {
  final PageController _pageCtrl = PageController(viewportFraction: 0.90);
  final GlobalKey _songsCardKey = GlobalKey();
  final GlobalKey _artistsCardKey = GlobalKey();

  int _pageIndex = 0;
  int _paletteIndex = 0;
  int _songCount = 10;
  int _artistChipCount = 3;
  bool _busy = false;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<File?> _captureCurrentCardPng() async {
    final key = _pageIndex == 0 ? _songsCardKey : _artistsCardKey;
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final bytes = byteData.buffer.asUint8List();
    final tempDir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final kind = _pageIndex == 0 ? 'songs' : 'artists';
    final file = File('${tempDir.path}/vexatune_recap_${kind}_$ts.png');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> _saveImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final tempFile = await _captureCurrentCardPng();
      if (tempFile == null) return;

      // Save to Pictures/Vexatune when accessible, otherwise fall back to app docs dir + share
      String savedPath = tempFile.path;
      try {
        final picturesDir = Directory('/storage/emulated/0/Pictures/Vexatune');
        if (!await picturesDir.exists()) {
          await picturesDir.create(recursive: true);
        }
        final fileName = tempFile.uri.pathSegments.last;
        final dest = File('${picturesDir.path}/$fileName');
        await tempFile.copy(dest.path);
        savedPath = dest.path;
      } catch (_) {
        final docs = await getApplicationDocumentsDirectory();
        final fileName = tempFile.uri.pathSegments.last;
        final dest = File('${docs.path}/$fileName');
        await tempFile.copy(dest.path);
        savedPath = dest.path;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved recap image to $savedPath'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save image. Try Share instead.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv() async {
    final appState = context.read<AppState>();
    final csv = appState.generatePlayStatsCsv();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/vexatune_play_stats.csv');
    await file.writeAsString(csv);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Vexatune Play Statistics (CSV)',
    );
  }

  Future<void> _shareCurrentCard() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await _captureCurrentCardPng();
      if (file == null) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Vexatune Recap • ${widget.periodLabel}',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showCountMenu() {
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1F2227),
            title: const Text(
              'Recap Display',
              style: TextStyle(color: Colors.white, fontSize: 17),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final n in [5, 10])
                    RadioListTile<int>(
                      value: n,
                      groupValue: _songCount,
                      activeColor: _kRecapPalettes[_paletteIndex].accent,
                      title: Text(
                        '$n songs',
                        style: const TextStyle(color: Colors.white),
                      ),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _songCount = v);
                        setModalState(() {});
                      },
                    ),
                  const Divider(color: Colors.white24),
                  for (var a = 0; a <= 5; a++)
                    RadioListTile<int>(
                      value: a,
                      groupValue: _artistChipCount,
                      activeColor: _kRecapPalettes[_paletteIndex].accent,
                      title: Text(
                        a == 1 ? '1 artist' : '$a artists',
                        style: const TextStyle(color: Colors.white),
                      ),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _artistChipCount = v);
                        setModalState(() {});
                      },
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showPalettePicker() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF23252A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(18),
        content: Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: List.generate(_kRecapPalettes.length, (i) {
            final p = _kRecapPalettes[i];
            final selected = i == _paletteIndex;
            return GestureDetector(
              onTap: () {
                setState(() => _paletteIndex = i);
                Navigator.of(ctx).pop();
              },
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: p.bg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? p.accent : Colors.white24,
                    width: selected ? 2.4 : 1,
                  ),
                ),
                child: Icon(
                  selected ? Icons.check_rounded : Icons.palette_rounded,
                  color: p.accent,
                  size: 22,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  void _showSaveMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF222428),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined, color: Colors.white),
              title: const Text(
                'Save to gallery',
                style: TextStyle(color: Colors.white, fontSize: 15.5),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _saveImage();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.table_chart_outlined,
                color: Colors.white,
              ),
              title: const Text(
                'Export to CSV file',
                style: TextStyle(color: Colors.white, fontSize: 15.5),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _exportCsv();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final palette = _kRecapPalettes[_paletteIndex];
    final items = appState.mostPlayedWithCounts(sinceMs: widget.sinceMs);

    final totalSeconds = items.fold<int>(
      0,
      (sum, e) => sum + e.track.duration.inSeconds * e.count,
    );
    final totalHours = totalSeconds ~/ 3600;
    final hoursLabel = totalHours > 0
        ? '$totalHours hours+'
        : '${(totalSeconds ~/ 60).clamp(1, 59)} min+';

    // Aggregate plays per artist
    final artistTotals = <String, int>{};
    var totalPlays = 0;
    for (final e in items) {
      final artist = e.track.artist.trim().isEmpty
          ? 'Unknown Artist'
          : e.track.artist.trim();
      artistTotals[artist] = (artistTotals[artist] ?? 0) + e.count;
      totalPlays += e.count;
    }
    final rankedArtists = artistTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topSongs = items.take(_songCount).toList();
    final topArtists = rankedArtists.take(10).toList();

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Top control buttons (Close • Count • Palette)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CircleControlBtn(
                  bg: palette.bg,
                  fg: palette.accent,
                  onTap: () => Navigator.of(context).pop(),
                  child: const Icon(Icons.close_rounded, size: 22),
                ),
                _CircleControlBtn(
                  bg: palette.bg,
                  fg: palette.accent,
                  onTap: _showCountMenu,
                  child: Text(
                    '$_songCount',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _CircleControlBtn(
                  bg: palette.bg,
                  fg: palette.accent,
                  onTap: _showPalettePicker,
                  child: const Icon(Icons.palette_rounded, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Swipeable Recap Cards
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        'Play some songs to generate your recap!',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.65),
                          fontSize: 14,
                        ),
                      ),
                    )
                  : PageView(
                      controller: _pageCtrl,
                      onPageChanged: (i) => setState(() => _pageIndex = i),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Center(
                            child: RepaintBoundary(
                              key: _songsCardKey,
                              child: _TopSongsCard(
                                palette: palette,
                                periodLabel: widget.periodLabel,
                                hoursLabel: hoursLabel,
                                artistChips: rankedArtists
                                    .take(_artistChipCount)
                                    .toList(),
                                totalPlays: totalPlays,
                                songs: topSongs,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Center(
                            child: RepaintBoundary(
                              key: _artistsCardKey,
                              child: _TopArtistsCard(
                                palette: palette,
                                periodLabel: widget.periodLabel,
                                hoursLabel: hoursLabel,
                                artists: topArtists,
                                totalPlays: totalPlays,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: 10),
            // Dot indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (i) {
                final active = i == _pageIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 14 : 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: active
                        ? palette.accent
                        : palette.accent.withOpacity(0.32),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),

            // Bottom Save & Share buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
              child: Row(
                children: [
                  Expanded(
                    child: _PillActionBtn(
                      bg: palette.bg,
                      fg: palette.accent,
                      icon: Icons.save_rounded,
                      label: 'SAVE',
                      onTap: items.isEmpty ? null : _showSaveMenu,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _PillActionBtn(
                      bg: palette.bg,
                      fg: palette.accent,
                      icon: Icons.share_rounded,
                      label: _busy ? 'WAIT...' : 'SHARE',
                      onTap: items.isEmpty || _busy ? null : _shareCurrentCard,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleControlBtn extends StatelessWidget {
  final Color bg;
  final Color fg;
  final VoidCallback onTap;
  final Widget child;

  const _CircleControlBtn({
    required this.bg,
    required this.fg,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: IconTheme(
              data: IconThemeData(color: fg),
              child: DefaultTextStyle(
                style: TextStyle(color: fg),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillActionBtn extends StatelessWidget {
  final Color bg;
  final Color fg;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _PillActionBtn({
    required this.bg,
    required this.fg,
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: fg, size: 19),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopSongsCard extends StatelessWidget {
  final _RecapPalette palette;
  final String periodLabel;
  final String hoursLabel;
  final List<MapEntry<String, int>> artistChips;
  final int totalPlays;
  final List<({Track track, int count})> songs;

  const _TopSongsCard({
    required this.palette,
    required this.periodLabel,
    required this.hoursLabel,
    required this.artistChips,
    required this.totalPlays,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(palette: palette, periodLabel: periodLabel),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _StatPill(
                palette: palette,
                icon: Icons.timer_outlined,
                text: hoursLabel,
              ),
              ...artistChips.map((a) {
                final pct = totalPlays > 0
                    ? ((a.value / totalPlays) * 100).round()
                    : 0;
                return _StatPill(
                  palette: palette,
                  text: '$pct% ${a.key}',
                );
              }),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(songs.length, (i) {
            final item = songs[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: palette.text.withOpacity(0.55),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TrackArtwork(
                    songId: item.track.id,
                    size: 26,
                    borderRadius: 5,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: item.track.title,
                            style: TextStyle(
                              color: palette.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(
                            text: ' • ${item.track.artist}',
                            style: TextStyle(
                              color: palette.text.withOpacity(0.75),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${item.count}',
                      style: TextStyle(
                        color: palette.badgeText,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 10),
          _CardFooter(palette: palette),
        ],
      ),
    );
  }
}

class _TopArtistsCard extends StatelessWidget {
  final _RecapPalette palette;
  final String periodLabel;
  final String hoursLabel;
  final List<MapEntry<String, int>> artists;
  final int totalPlays;

  const _TopArtistsCard({
    required this.palette,
    required this.periodLabel,
    required this.hoursLabel,
    required this.artists,
    required this.totalPlays,
  });

  @override
  Widget build(BuildContext context) {
    final maxPlays = artists.isEmpty ? 1 : artists.first.value;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(palette: palette, periodLabel: periodLabel),
          const SizedBox(height: 12),
          _StatPill(
            palette: palette,
            icon: Icons.timer_outlined,
            text: hoursLabel,
          ),
          const SizedBox(height: 16),
          ...List.generate(artists.length, (i) {
            final a = artists[i];
            final pct = totalPlays > 0 ? (a.value / totalPlays) * 100 : 0.0;
            final barFrac = (a.value / maxPlays).clamp(0.06, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: palette.text.withOpacity(0.55),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: barFrac,
                            minHeight: 3,
                            backgroundColor: palette.accent.withOpacity(0.18),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(palette.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${pct.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 10),
          _CardFooter(palette: palette),
        ],
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  final _RecapPalette palette;
  final String periodLabel;

  const _CardHeader({required this.palette, required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const VexatuneLogo(size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vexatune',
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Most played • $periodLabel',
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final _RecapPalette palette;
  final IconData? icon;
  final String text;

  const _StatPill({
    required this.palette,
    this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.accent.withOpacity(0.45), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: palette.accent),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: palette.accent.withOpacity(0.92),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardFooter extends StatelessWidget {
  final _RecapPalette palette;
  const _CardFooter({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: palette.accent.withOpacity(0.32),
              width: 0.8,
            ),
          ),
          child: Text(
            '100% Offline • Vexatune',
            style: TextStyle(
              color: palette.accent.withOpacity(0.75),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
