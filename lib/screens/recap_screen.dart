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

class _StudioPalette {
  final String name;
  final Color bgTop;
  final Color bgBottom;
  final Color accent;
  final Color text;
  final Color muted;
  final Color chipBg;

  const _StudioPalette({
    required this.name,
    required this.bgTop,
    required this.bgBottom,
    required this.accent,
    required this.text,
    required this.muted,
    required this.chipBg,
  });
}

const List<_StudioPalette> _kStudioPalettes = [
  _StudioPalette(
    name: 'Carbon Mint',
    bgTop: Color(0xFF0E1412),
    bgBottom: Color(0xFF050807),
    accent: Color(0xFF39E58C),
    text: Color(0xFFF2FFF8),
    muted: Color(0xFF8AA899),
    chipBg: Color(0xFF15241E),
  ),
  _StudioPalette(
    name: 'Midnight Velvet',
    bgTop: Color(0xFF1A1026),
    bgBottom: Color(0xFF090510),
    accent: Color(0xFFC084FC),
    text: Color(0xFFFAF5FF),
    muted: Color(0xFFA890BE),
    chipBg: Color(0xFF28193B),
  ),
  _StudioPalette(
    name: 'Solar Dusk',
    bgTop: Color(0xFF26120B),
    bgBottom: Color(0xFF0D0604),
    accent: Color(0xFFFF7A45),
    text: Color(0xFFFFF4EE),
    muted: Color(0xFFBC8E7D),
    chipBg: Color(0xFF361B12),
  ),
  _StudioPalette(
    name: 'Cyber Cobalt',
    bgTop: Color(0xFF0C1A33),
    bgBottom: Color(0xFF050A14),
    accent: Color(0xFF38BDF8),
    text: Color(0xFFF0F9FF),
    muted: Color(0xFF86A7C7),
    chipBg: Color(0xFF13274A),
  ),
  _StudioPalette(
    name: 'Espresso Cream',
    bgTop: Color(0xFFF6EFE6),
    bgBottom: Color(0xFFE7DACB),
    accent: Color(0xFF7C3F23),
    text: Color(0xFF261710),
    muted: Color(0xFF7A6355),
    chipBg: Color(0xFFEFE4D6),
  ),
  _StudioPalette(
    name: 'Glacier Slate',
    bgTop: Color(0xFFEEF3F8),
    bgBottom: Color(0xFFD8E3EE),
    accent: Color(0xFF0F4C81),
    text: Color(0xFF0F1E2E),
    muted: Color(0xFF566B82),
    chipBg: Color(0xFFE1E9F2),
  ),
  _StudioPalette(
    name: 'Sakura Ink',
    bgTop: Color(0xFF231119),
    bgBottom: Color(0xFF0E060A),
    accent: Color(0xFFFB7185),
    text: Color(0xFFFFF1F3),
    muted: Color(0xFFBA8D98),
    chipBg: Color(0xFF331825),
  ),
  _StudioPalette(
    name: 'Nordic Mist',
    bgTop: Color(0xFF102022),
    bgBottom: Color(0xFF070F10),
    accent: Color(0xFF2DD4BF),
    text: Color(0xFFF0FDFA),
    muted: Color(0xFF80ABA8),
    chipBg: Color(0xFF172F31),
  ),
  _StudioPalette(
    name: 'Terracotta',
    bgTop: Color(0xFF3A1F18),
    bgBottom: Color(0xFF1C0E0B),
    accent: Color(0xFFFDBA74),
    text: Color(0xFFFFF7ED),
    muted: Color(0xFFCFA394),
    chipBg: Color(0xFF4A2820),
  ),
  _StudioPalette(
    name: 'Monochrome',
    bgTop: Color(0xFF1C1C1E),
    bgBottom: Color(0xFF0A0A0B),
    accent: Color(0xFFE5E5EA),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFF8E8E93),
    chipBg: Color(0xFF2C2C2E),
  ),
];

String _primaryArtistName(String raw) {
  final cleaned = raw.trim();
  if (cleaned.isEmpty) return 'Unknown Artist';
  final split = cleaned.split(RegExp(r',|feat\.|ft\.|&', caseSensitive: false));
  final first = split.first.trim();
  return first.isEmpty ? cleaned : first;
}

/// Original Vexatune Studio Poster Listening Recap:
/// - Diagonal gradient poster layout with oversized TOP 5 / TOP 10 header
/// - 3-column KPI bar (Listened, Top Artist, Plays) with zero overflow
/// - 2 swipeable cards: Top Songs & Top Artists share breakdown
/// - 10 named studio palettes, PNG save, CSV export, and native Share sheet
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
  final PageController _pageCtrl = PageController(viewportFraction: 0.92);
  final GlobalKey _songsCardKey = GlobalKey();
  final GlobalKey _artistsCardKey = GlobalKey();

  int _pageIndex = 0;
  int _paletteIndex = 0;
  int _songCount = 10;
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
        subject: 'Vexatune Recap - ${widget.periodLabel}',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showPaletteSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14161A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Poster Theme',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.8,
                ),
                itemCount: _kStudioPalettes.length,
                itemBuilder: (_, i) {
                  final p = _kStudioPalettes[i];
                  final selected = i == _paletteIndex;
                  return Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        setState(() => _paletteIndex = i);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [p.bgTop, p.bgBottom],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? p.accent : Colors.white12,
                            width: selected ? 1.8 : 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 28,
                              decoration: BoxDecoration(
                                color: p.accent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(Icons.check_rounded, color: p.accent, size: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSaveMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF181A1F),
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
                'Save poster to gallery',
                style: TextStyle(color: Colors.white, fontSize: 15),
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
                'Export play stats (CSV)',
                style: TextStyle(color: Colors.white, fontSize: 15),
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
    final palette = _kStudioPalettes[_paletteIndex];
    final items = appState.mostPlayedWithCounts(sinceMs: widget.sinceMs);

    final totalSeconds = items.fold<int>(
      0,
      (sum, e) => sum + e.track.duration.inSeconds * e.count,
    );
    final totalHours = totalSeconds ~/ 3600;
    final hoursLabel = totalHours > 0
        ? '${totalHours}h+'
        : '${(totalSeconds ~/ 60).clamp(1, 59)}m';

    // Aggregate plays per primary artist so long collab names never overflow
    final artistTotals = <String, int>{};
    var totalPlays = 0;
    for (final e in items) {
      final artist = _primaryArtistName(e.track.artist);
      artistTotals[artist] = (artistTotals[artist] ?? 0) + e.count;
      totalPlays += e.count;
    }
    final rankedArtists = artistTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topSongs = items.take(_songCount).toList();
    final topArtists = rankedArtists.take(_songCount).toList();
    final topArtistName =
        rankedArtists.isNotEmpty ? rankedArtists.first.key : '-';

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: Close, Top 5 / Top 10 segmented pill, Theme button
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [5, 10].map((n) {
                        final selected = _songCount == n;
                        return GestureDetector(
                          onTap: () => setState(() => _songCount = n),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? palette.accent
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'Top $n',
                              style: TextStyle(
                                color: selected
                                    ? palette.bgBottom
                                    : Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Poster theme',
                    icon: Icon(Icons.color_lens_outlined, color: palette.accent),
                    onPressed: _showPaletteSheet,
                  ),
                ],
              ),
            ),

            // Swipeable posters fitted cleanly so footer never clips off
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: RepaintBoundary(
                                key: _songsCardKey,
                                child: SizedBox(
                                  width: 340,
                                  child: _StudioSongsPoster(
                                    palette: palette,
                                    periodLabel: widget.periodLabel,
                                    songCount: _songCount,
                                    hoursLabel: hoursLabel,
                                    topArtistName: topArtistName,
                                    totalPlays: totalPlays,
                                    songs: topSongs,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: RepaintBoundary(
                                key: _artistsCardKey,
                                child: SizedBox(
                                  width: 340,
                                  child: _StudioArtistsPoster(
                                    palette: palette,
                                    periodLabel: widget.periodLabel,
                                    artistCount: _songCount,
                                    hoursLabel: hoursLabel,
                                    topArtistName: topArtistName,
                                    totalPlays: totalPlays,
                                    artists: topArtists,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (i) {
                final active = i == _pageIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 6,
                  height: 5,
                  decoration: BoxDecoration(
                    color: active ? palette.accent : Colors.white24,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),

            // Bottom actions
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: items.isEmpty ? null : _showSaveMenu,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Save'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: items.isEmpty || _busy
                          ? null
                          : _shareCurrentCard,
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: Text(_busy ? 'Exporting...' : 'Share'),
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.accent,
                        foregroundColor: palette.bgBottom,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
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

class _StudioSongsPoster extends StatelessWidget {
  final _StudioPalette palette;
  final String periodLabel;
  final int songCount;
  final String hoursLabel;
  final String topArtistName;
  final int totalPlays;
  final List<({Track track, int count})> songs;

  const _StudioSongsPoster({
    required this.palette,
    required this.periodLabel,
    required this.songCount,
    required this.hoursLabel,
    required this.topArtistName,
    required this.totalPlays,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.bgTop, palette.bgBottom],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: palette.accent.withOpacity(0.28),
          width: 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PosterHeader(
            palette: palette,
            kicker: 'TRACKS RECAP',
            headline: 'TOP $songCount',
            periodLabel: periodLabel,
          ),
          const SizedBox(height: 14),
          _KpiStrip(
            palette: palette,
            hoursLabel: hoursLabel,
            topArtistName: topArtistName,
            totalPlays: totalPlays,
          ),
          const SizedBox(height: 14),
          ...List.generate(songs.length, (i) {
            final item = songs[i];
            final rank = (i + 1).toString().padLeft(2, '0');
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.chipBg.withOpacity(0.72),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        rank,
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TrackArtwork(
                      songId: item.track.id,
                      size: 30,
                      borderRadius: 7,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _primaryArtistName(item.track.artist),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: palette.accent.withOpacity(0.65),
                          width: 0.9,
                        ),
                      ),
                      child: Text(
                        '${item.count}x',
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 10),
          _PosterFooter(palette: palette, periodLabel: periodLabel),
        ],
      ),
    );
  }
}

class _StudioArtistsPoster extends StatelessWidget {
  final _StudioPalette palette;
  final String periodLabel;
  final int artistCount;
  final String hoursLabel;
  final String topArtistName;
  final int totalPlays;
  final List<MapEntry<String, int>> artists;

  const _StudioArtistsPoster({
    required this.palette,
    required this.periodLabel,
    required this.artistCount,
    required this.hoursLabel,
    required this.topArtistName,
    required this.totalPlays,
    required this.artists,
  });

  @override
  Widget build(BuildContext context) {
    final maxPlays = artists.isEmpty ? 1 : artists.first.value;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.bgTop, palette.bgBottom],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: palette.accent.withOpacity(0.28),
          width: 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PosterHeader(
            palette: palette,
            kicker: 'ARTISTS RECAP',
            headline: 'TOP $artistCount',
            periodLabel: periodLabel,
          ),
          const SizedBox(height: 14),
          _KpiStrip(
            palette: palette,
            hoursLabel: hoursLabel,
            topArtistName: topArtistName,
            totalPlays: totalPlays,
          ),
          const SizedBox(height: 16),
          ...List.generate(artists.length, (i) {
            final a = artists[i];
            final rank = (i + 1).toString().padLeft(2, '0');
            final pct = totalPlays > 0 ? (a.value / totalPlays) * 100 : 0.0;
            final frac = (a.value / maxPlays).clamp(0.08, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          rank,
                          style: TextStyle(
                            color: palette.accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          a.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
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
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.only(left: 24),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: frac,
                        minHeight: 5,
                        backgroundColor: palette.chipBg,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(palette.accent),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          _PosterFooter(palette: palette, periodLabel: periodLabel),
        ],
      ),
    );
  }
}

class _PosterHeader extends StatelessWidget {
  final _StudioPalette palette;
  final String kicker;
  final String headline;
  final String periodLabel;

  const _PosterHeader({
    required this.palette,
    required this.kicker,
    required this.headline,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VEXATUNE  |  $kicker',
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                headline,
                style: TextStyle(
                  color: palette.text,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.0,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                periodLabel.toUpperCase(),
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
        const VexatuneLogo(size: 38),
      ],
    );
  }
}

class _KpiStrip extends StatelessWidget {
  final _StudioPalette palette;
  final String hoursLabel;
  final String topArtistName;
  final int totalPlays;

  const _KpiStrip({
    required this.palette,
    required this.hoursLabel,
    required this.topArtistName,
    required this.totalPlays,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: palette.chipBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: palette.accent.withOpacity(0.16),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          _KpiCell(
            palette: palette,
            label: 'TIME',
            value: hoursLabel,
          ),
          _KpiDivider(color: palette.muted),
          Expanded(
            flex: 2,
            child: _KpiCell(
              palette: palette,
              label: 'TOP ARTIST',
              value: topArtistName,
            ),
          ),
          _KpiDivider(color: palette.muted),
          _KpiCell(
            palette: palette,
            label: 'PLAYS',
            value: '$totalPlays',
          ),
        ],
      ),
    );
  }
}

class _KpiCell extends StatelessWidget {
  final _StudioPalette palette;
  final String label;
  final String value;

  const _KpiCell({
    required this.palette,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: palette.muted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiDivider extends StatelessWidget {
  final Color color;
  const _KpiDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      color: color.withOpacity(0.28),
    );
  }
}

class _PosterFooter extends StatelessWidget {
  final _StudioPalette palette;
  final String periodLabel;

  const _PosterFooter({required this.palette, required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Divider(height: 1, color: palette.muted.withOpacity(0.22)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'VEXATUNE',
              style: TextStyle(
                color: palette.accent,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            Text(
              'OFFLINE  |  ${periodLabel.toUpperCase()}',
              style: TextStyle(
                color: palette.muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
