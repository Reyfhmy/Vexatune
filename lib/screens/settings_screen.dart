import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_strings.dart';
import '../data/changelog.dart';
import '../models/theme_model.dart';
import '../widgets/changelog_sheet.dart';
import '../services/app_state.dart';
import '../widgets/vexatune_surface.dart';

/// Clean grouped collapsible Settings with clear descriptions for every option
/// and strict Zero UI Reset scroll preservation.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _pickCustomColor({
    required BuildContext context,
    required String title,
    required Color initial,
    required ValueChanged<Color> onPick,
  }) async {
    Color temp = initial;
    final selected = await showDialog<Color>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: initial,
            onColorChanged: (c) => temp = c,
            enableAlpha: false,
            displayThumbColor: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, temp),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (selected != null) onPick(selected);
  }

  Future<void> _exportBackup(BuildContext context) async {
    final appState = context.read<AppState>();
    final json = appState.storage.exportBackupJson();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/vexatune_backup.json');
    await file.writeAsString(json);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Vexatune Music Player Backup',
    );
  }

  Future<void> _importBackup(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.single.path == null) return;
    final content = await File(result.files.single.path!).readAsString();
    if (!context.mounted) return;
    final ok = await context.read<AppState>().importBackupJson(content);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Backup restored successfully.' : 'Invalid Vexatune backup JSON.',
        ),
      ),
    );
  }

  Future<void> _exportPlayStatsCsv(BuildContext context) async {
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

  void _showHiddenTracksDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => Consumer<AppState>(
        builder: (_, state, __) {
          final hiddenPaths = state.hiddenTracks.toList();
          final hiddenTracksMap = {
            for (final t in state.allTracks) t.path: t,
          };
          return AlertDialog(
            title: Text('Hidden Tracks (${hiddenPaths.length})'),
            content: hiddenPaths.isEmpty
                ? const Text('No hidden tracks right now.')
                : SizedBox(
                    width: double.maxFinite,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: hiddenPaths.length,
                      itemBuilder: (_, idx) {
                        final path = hiddenPaths[idx];
                        final track = hiddenTracksMap[path];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            track?.title ?? path.split('/').last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: track != null
                              ? Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                          trailing: IconButton(
                            tooltip: 'Unhide',
                            icon: const Icon(Icons.visibility_rounded, size: 20),
                            onPressed: () => state.unhideTrack(path),
                          ),
                        );
                      },
                    ),
                  ),
            actions: [
              if (hiddenPaths.isNotEmpty)
                TextButton(
                  onPressed: () {
                    state.unhideAllTracks();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Unhide All'),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showFormatsInfoDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supported Formats & Storage'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Library: ${appState.allTracks.length} tracks in ${appState.allFolders.length} folders',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            const Text(
              'Supported Audio Formats (ExoPlayer):',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 4),
            const Text(
              '.mp3, .m4a, .m4b, .aac, .mka, .mkv, .wav, .ogg, .opus, .flac, .webm',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            const Text(
              'Lyrics Formats:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 4),
            const Text(
              '.lrc (synced with [mm:ss.xx] ms) and .txt (plain text)',
              style: TextStyle(fontSize: 12.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final bottomPadding = context.select<AppState, bool>(
          (s) => s.currentTrack != null,
        )
        ? 216.0
        : 138.0;
    final textColor = context.select<AppState, Color>(
      (s) => s.themeSettings.textColor,
    );
    final muted = context.select<AppState, Color>(
      (s) => s.themeSettings.mutedTextColor,
    );
    final langCode = context.select<AppState, String>((s) => s.appLanguage);
    final strings = AppStrings.of(langCode);

    return ListView(
      key: const PageStorageKey<String>('settings_scroll_list'),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.settingsTitle,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.settingsSubtitle,
                      style: TextStyle(color: muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => showChangelogSheet(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: textColor.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          kAppVersionLabel,
                          style: TextStyle(
                            color: textColor.withOpacity(0.78),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: textColor.withOpacity(0.65),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 1. Appearance & Theme
        _SectionCard(
          storageKey: 'sec_appearance',
          icon: Icons.palette_rounded,
          title: 'Appearance & Theme',
          subtitle: 'Background style, adaptive tint & colors',
          initiallyExpanded: true,
          child: Consumer<AppState>(
            builder: (context, appState, _) {
              final theme = appState.themeSettings;
              final accent = appState.effectiveAccent;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SubLabel('Surface style', theme.textColor,
                      hint: 'Gradient is lighter on battery & older phones'),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<SurfaceStyle>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: SurfaceStyle.solidGradient,
                          label: Text('Solid + Gradient'),
                        ),
                        ButtonSegment(
                          value: SurfaceStyle.frostedGlass,
                          label: Text('Frosted Glass'),
                        ),
                      ],
                      selected: {theme.surfaceStyle},
                      onSelectionChanged: (s) => appState.updateTheme(
                        theme.copyWith(surfaceStyle: s.first),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SettingSwitch(
                    title: 'Adaptive album color',
                    subtitle: 'Automatically tint buttons & highlights to match the current song cover',
                    value: theme.adaptiveAlbumColor,
                    accent: accent,
                    textColor: theme.textColor,
                    mutedColor: theme.mutedTextColor,
                    onChanged: (v) => appState.updateTheme(
                      theme.copyWith(adaptiveAlbumColor: v),
                    ),
                  ),
                  _SubDivider(color: theme.textColor),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SubLabel('Background color', theme.textColor),
                      TextButton(
                        onPressed: () => _pickCustomColor(
                          context: context,
                          title: 'Custom Background Color',
                          initial: theme.primaryColor,
                          onPick: (c) => appState.updateTheme(
                            theme.copyWith(primaryColor: c),
                          ),
                        ),
                        child: const Text('Custom'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: kPrimaryColorPresets.map((preset) {
                      final selected =
                          theme.primaryColor.value == preset.color.value;
                      return Tooltip(
                        message: preset.name,
                        child: GestureDetector(
                          onTap: () => appState.updateTheme(
                            theme.copyWith(primaryColor: preset.color),
                          ),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: preset.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? accent
                                    : theme.textColor.withOpacity(0.26),
                                width: selected ? 2.6 : 1.0,
                              ),
                            ),
                            child: selected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: preset.isLight
                                        ? Colors.black
                                        : Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SubLabel('Accent color', theme.textColor),
                      TextButton(
                        onPressed: () => _pickCustomColor(
                          context: context,
                          title: 'Custom Accent Color',
                          initial: theme.accentColor,
                          onPick: (c) => appState.updateTheme(
                            theme.copyWith(
                              accentColor: c,
                              adaptiveAlbumColor: false,
                            ),
                          ),
                        ),
                        child: const Text('Custom'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: kAccentColorPresets.map((preset) {
                      final selected =
                          theme.accentColor.value == preset.color.value &&
                              !theme.adaptiveAlbumColor;
                      return Tooltip(
                        message: preset.name,
                        child: GestureDetector(
                          onTap: () => appState.updateTheme(
                            theme.copyWith(
                              accentColor: preset.color,
                              adaptiveAlbumColor: false,
                            ),
                          ),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: preset.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? theme.textColor
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: selected
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            },
          ),
        ),

        // 2. Playback & Audio
        _SectionCard(
          storageKey: 'sec_audio',
          icon: Icons.graphic_eq_rounded,
          title: 'Playback & Audio',
          subtitle: 'Transitions, controls, Bluetooth & resume',
          child: Consumer<AppState>(
            builder: (context, appState, _) {
              final tc = appState.themeSettings.textColor;
              final mc = appState.themeSettings.mutedTextColor;
              final ac = appState.effectiveAccent;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SubLabel(
                    'Crossfade duration',
                    tc,
                    trailing: appState.crossfadeSec == 0
                        ? 'Gapless'
                        : '${appState.crossfadeSec.round()}s',
                    trailingColor: ac,
                    hint: 'Blend smoothly between tracks (0 = gapless)',
                  ),
                  Slider(
                    min: 0,
                    max: 12,
                    divisions: 12,
                    value: appState.crossfadeSec,
                    onChanged: appState.setCrossfadeSec,
                  ),
                  _SubLabel(
                    'Fade-in on play',
                    tc,
                    trailing:
                        appState.fadeInMs == 0 ? 'Off' : '${appState.fadeInMs} ms',
                    trailingColor: ac,
                    hint: 'Gradually raise volume when playback starts',
                  ),
                  Slider(
                    min: 0,
                    max: 1000,
                    divisions: 20,
                    value: appState.fadeInMs.toDouble(),
                    onChanged: (v) => appState.setFadeInMs(v.round()),
                  ),
                  _SubLabel(
                    'Fade-out on pause',
                    tc,
                    trailing: appState.fadeOutMs == 0
                        ? 'Off'
                        : '${appState.fadeOutMs} ms',
                    trailingColor: ac,
                    hint: 'Smoothly lower volume instead of stopping abruptly',
                  ),
                  Slider(
                    min: 0,
                    max: 1000,
                    divisions: 20,
                    value: appState.fadeOutMs.toDouble(),
                    onChanged: (v) => appState.setFadeOutMs(v.round()),
                  ),
                  _SettingSwitch(
                    title: 'Direct / bypass EQ',
                    subtitle: 'Turn off all equalizer & DSP effects for untouched lossless output',
                    value: appState.directBypass,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setDirectBypass,
                  ),
                  _SubDivider(color: tc),
                  _SubLabel(
                    'Rewind / fast-forward step',
                    tc,
                    hint: 'Jump distance for seek buttons on player & notification',
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 5, label: Text('5s')),
                        ButtonSegment(value: 10, label: Text('10s')),
                        ButtonSegment(value: 15, label: Text('15s')),
                        ButtonSegment(value: 30, label: Text('30s')),
                      ],
                      selected: {appState.seekStepSec},
                      onSelectionChanged: (s) => appState.setSeekStepSec(s.first),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SubLabel(
                    'Previous-button behavior',
                    tc,
                    hint: 'Restart the current song or jump straight to the previous track',
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 0, label: Text('Always Prev')),
                        ButtonSegment(value: 3, label: Text('>3s Restart')),
                        ButtonSegment(value: 5, label: Text('>5s Restart')),
                      ],
                      selected: {appState.prevRestartThresholdSec},
                      onSelectionChanged: (s) =>
                          appState.setPrevRestartThresholdSec(s.first),
                    ),
                  ),
                  _SubDivider(color: tc),
                  _SettingSwitch(
                    title: 'Pause on headset disconnect',
                    subtitle: 'Stop music automatically when wired or Bluetooth audio disconnects',
                    value: appState.pauseOnDisconnect,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setPauseOnDisconnect,
                  ),
                  _SettingSwitch(
                    title: 'Resume on headset connect',
                    subtitle: 'Continue playback automatically when headphones reconnect',
                    value: appState.resumeOnConnect,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setResumeOnConnect,
                  ),
                  if (appState.resumeOnConnect)
                    CheckboxListTile(
                      contentPadding: const EdgeInsets.only(left: 12),
                      dense: true,
                      title: Text(
                        'Only if paused by disconnect before',
                        style: TextStyle(color: tc, fontSize: 13),
                      ),
                      value: appState.resumeOnlyIfPausedByDisconnect,
                      activeColor: ac,
                      onChanged: (v) => appState
                          .setResumeOnlyIfPausedByDisconnect(v ?? true),
                    ),
                  _SettingSwitch(
                    title: 'Remember position per track',
                    subtitle: 'Saves your spot inside podcasts, audiobooks & long mixes',
                    value: appState.rememberPositionPerTrack,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setRememberPositionPerTrack,
                  ),
                  if (appState.rememberPositionPerTrack)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: appState.clearSavedTrackPositions,
                        icon: const Icon(Icons.cleaning_services_outlined, size: 16),
                        label: const Text('Clear saved track positions'),
                      ),
                    ),
                ],
              );
            },
          ),
        ),

        // 3. Lyrics & Sync
        _SectionCard(
          storageKey: 'sec_lyrics',
          icon: Icons.lyrics_rounded,
          title: 'Lyrics & Sync',
          subtitle: 'Local .lrc / .txt detection & screen awake',
          child: Consumer<AppState>(
            builder: (context, appState, _) {
              final tc = appState.themeSettings.textColor;
              final mc = appState.themeSettings.mutedTextColor;
              final ac = appState.effectiveAccent;
              return Column(
                children: [
                  _SettingSwitch(
                    title: 'Auto-detect sidecar lyrics',
                    subtitle: 'Automatically load matching .lrc or .txt files saved next to your songs',
                    value: appState.autoLoadSidecarLyrics,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setAutoLoadSidecarLyrics,
                  ),
                  _SettingSwitch(
                    title: 'Keep screen awake on Lyrics tab',
                    subtitle: 'Prevent your screen from turning off while reading lyrics',
                    value: appState.keepScreenOnLyrics,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setKeepScreenOnLyrics,
                  ),
                ],
              );
            },
          ),
        ),

        // 4. Library & Storage
        _SectionCard(
          storageKey: 'sec_library',
          icon: Icons.folder_rounded,
          title: 'Library & Storage',
          subtitle: 'Scanning rules, sorting, hidden songs & RAM savers',
          child: Consumer<AppState>(
            builder: (context, appState, _) {
              final tc = appState.themeSettings.textColor;
              final mc = appState.themeSettings.mutedTextColor;
              final ac = appState.effectiveAccent;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SubLabel(
                    'Minimum track duration',
                    tc,
                    trailing: '${appState.minDurationSec}s',
                    trailingColor: ac,
                    hint: 'Ignore short notification tones & sound effects',
                  ),
                  Slider(
                    min: 0,
                    max: 60,
                    divisions: 12,
                    value: appState.minDurationSec.toDouble().clamp(0, 60),
                    onChanged: (v) => appState.setMinDurationSec(v.round()),
                  ),
                  _SettingSwitch(
                    title: 'Show file names instead of tags',
                    subtitle: 'Useful if your MP3s have missing or messy title tags',
                    value: appState.showFileNames,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setShowFileNames,
                  ),
                  _SettingSwitch(
                    title: 'Load album art',
                    subtitle: 'Turn off to reduce RAM usage & save battery on low-end devices',
                    value: appState.loadAlbumArt,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setLoadAlbumArt,
                  ),
                  _SettingSwitch(
                    title: 'Ignore "A", "An", "The" when sorting',
                    subtitle: 'Sort "The Night" under N instead of grouping everything under T',
                    value: appState.ignoreArticlesSort,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setIgnoreArticlesSort,
                  ),
                  _SettingSwitch(
                    title: 'Auto-scan on launch',
                    subtitle: 'Refresh your music list automatically in the background each time you open Vexatune',
                    value: appState.autoScanOnLaunch,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setAutoScanOnLaunch,
                  ),
                  _SettingSwitch(
                    title: 'Split multi-artist tags',
                    subtitle: 'Match artists separated by ,  &  /  ;  or feat. when searching',
                    value: appState.splitMultiTags,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setSplitMultiTags,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed:
                            appState.isScanning ? null : appState.rescanLibrary,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Rescan Storage'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _showHiddenTracksDialog(context, appState),
                        icon: const Icon(Icons.visibility_off_outlined, size: 18),
                        label: Text('Hidden (${appState.hiddenTracks.length})'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _showFormatsInfoDialog(context, appState),
                        icon: const Icon(Icons.info_outline_rounded, size: 18),
                        label: const Text('Formats & Info'),
                      ),
                    ],
                  ),
                  if (appState.allFolders.isNotEmpty) ...[
                    _SubDivider(color: tc),
                    _SubLabel(
                      'Included folders',
                      tc,
                      hint: 'Uncheck folders you want to skip during scans',
                    ),
                    const SizedBox(height: 6),
                    ...appState.allFolders.map((folder) {
                      final excluded = appState.excludedFolders.contains(folder);
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          folder.split('/').last,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: tc, fontSize: 13.5),
                        ),
                        subtitle: Text(
                          folder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: mc, fontSize: 11),
                        ),
                        value: !excluded,
                        activeColor: ac,
                        onChanged: (_) => appState.toggleExcludedFolder(folder),
                      );
                    }),
                  ],
                ],
              );
            },
          ),
        ),

        // 5. Interface & Notifications
        _SectionCard(
          storageKey: 'sec_gestures',
          icon: Icons.touch_app_rounded,
          title: 'Interface & Notifications',
          subtitle: 'Visualizer, media controls & swipe gestures',
          child: Consumer<AppState>(
            builder: (context, appState, _) {
              final tc = appState.themeSettings.textColor;
              final mc = appState.themeSettings.mutedTextColor;
              final ac = appState.effectiveAccent;
              final strings = AppStrings.of(appState.appLanguage);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      strings.languageTitle,
                      style: TextStyle(
                        color: tc,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      strings.languageSubtitle,
                      style: TextStyle(color: mc, fontSize: 11.5),
                    ),
                    trailing: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: appState.appLanguage,
                        dropdownColor: appState.themeSettings.isLight
                            ? Colors.white
                            : const Color(0xFF1E2228),
                        style: TextStyle(
                          color: tc,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        onChanged: (code) {
                          if (code != null) appState.setAppLanguage(code);
                        },
                        items: AppStrings.supported
                            .map(
                              (lang) => DropdownMenuItem<String>(
                                value: lang.code,
                                child: Text(lang.displayName),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  _SubDivider(color: tc),
                  _SettingSwitch(
                    title: 'Real-time waveform visualizer',
                    subtitle: 'Show animated audio bars reacting to your music on Now Playing',
                    value: appState.showVisualizer,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setShowVisualizer,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton.icon(
                      onPressed: appState.enableLiveVisualizer,
                      icon: const Icon(Icons.graphic_eq_rounded, size: 18),
                      label: const Text('Grant Live Beat Sync Permission'),
                    ),
                  ),
                  _SubDivider(color: tc),
                  _SettingSwitch(
                    title: 'Notification: -${appState.seekStepSec}s / +${appState.seekStepSec}s buttons',
                    subtitle: 'Add quick rewind & fast-forward buttons to the media shade',
                    value: appState.notifShowSeekButtons,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setNotifShowSeekButtons,
                  ),
                  _SettingSwitch(
                    title: 'Notification: close (X) button',
                    subtitle: 'Show an X button to stop playback and dismiss the notification',
                    value: appState.notifShowStopButton,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setNotifShowStopButton,
                  ),
                  _SettingSwitch(
                    title: 'Swipe gestures on Now Playing',
                    subtitle: 'Swipe horizontally on artwork area to skip tracks quickly',
                    value: appState.swipeSeekEnabled,
                    accent: ac,
                    textColor: tc,
                    mutedColor: mc,
                    onChanged: appState.setSwipeSeekEnabled,
                  ),
                ],
              );
            },
          ),
        ),

        // 6. Backup & About
        _SectionCard(
          storageKey: 'sec_backup',
          icon: Icons.backup_rounded,
          title: 'Backup & About',
          subtitle: 'Export playlists, stats & app version',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _exportBackup(context),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Export JSON'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _importBackup(context),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Import JSON'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _exportPlayStatsCsv(context),
                icon: const Icon(Icons.table_chart_outlined, size: 18),
                label: const Text('Export Play Stats (CSV)'),
              ),
              const SizedBox(height: 6),
              Consumer<AppState>(
                builder: (_, s, __) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SettingSwitch(
                      title: 'Automatic daily local backup',
                      subtitle: s.lastAutoBackupIso == null
                          ? 'Saves playlists, EQ & settings on your device once a day'
                          : 'Last saved: ${s.lastAutoBackupIso!.split('T').first}',
                      value: s.autoBackupEnabled,
                      accent: s.effectiveAccent,
                      textColor: s.themeSettings.textColor,
                      mutedColor: s.themeSettings.mutedTextColor,
                      onChanged: s.setAutoBackupEnabled,
                    ),
                    if (s.autoBackupEnabled)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: s.restoreLocalAutoBackup,
                          icon: const Icon(Icons.restore_rounded, size: 16),
                          label: const Text('Restore Latest Auto-Backup'),
                        ),
                      ),
                  ],
                ),
              ),
              _SubDivider(color: textColor),
              Row(
                children: [
                  const VexatuneLogo(size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Vexatune Music Player v$kAppVersion (Build $kAppBuild)\n100% Offline • Zero Trackers • Open Source',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => showChangelogSheet(context),
                  icon: const Icon(Icons.new_releases_rounded, size: 16),
                  label: const Text("What's New & Changelog"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textColor,
                    side: BorderSide(color: textColor.withOpacity(0.18)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String storageKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  final bool initiallyExpanded;

  const _SectionCard({
    required this.storageKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = context.select<AppState, Color>(
      (s) => s.themeSettings.textColor,
    );
    final muted = context.select<AppState, Color>(
      (s) => s.themeSettings.mutedTextColor,
    );
    final accent = context.select<AppState, Color>((s) => s.effectiveAccent);

    return VexatuneSurfaceCard(
      margin: const EdgeInsets.only(bottom: 12),
      borderRadius: 18,
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: PageStorageKey<String>(storageKey),
            initiallyExpanded: initiallyExpanded,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            collapsedShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 11.5),
          ),
          iconColor: accent,
          collapsedIconColor: textColor.withOpacity(0.55),
          childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [child],
        ),
        ),
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final Color accent;
  final Color textColor;
  final Color mutedColor;
  final ValueChanged<bool> onChanged;

  const _SettingSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.accent,
    required this.textColor,
    required this.mutedColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      visualDensity: const VisualDensity(vertical: -1),
      title: Text(
        title,
        style: TextStyle(
          color: textColor,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: mutedColor, fontSize: 11.5),
      ),
      value: value,
      activeColor: accent,
      onChanged: onChanged,
    );
  }
}

class _SubLabel extends StatelessWidget {
  final String label;
  final Color color;
  final String? hint;
  final String? trailing;
  final Color? trailingColor;

  const _SubLabel(
    this.label,
    this.color, {
    this.hint,
    this.trailing,
    this.trailingColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(
                  color: trailingColor ?? color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: 2),
          Text(
            hint!,
            style: TextStyle(
              color: color.withOpacity(0.58),
              fontSize: 11.5,
            ),
          ),
        ],
      ],
    );
  }
}

class _SubDivider extends StatelessWidget {
  final Color color;
  const _SubDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1, color: color.withOpacity(0.10)),
    );
  }
}
