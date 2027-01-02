import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/eq_model.dart';
import '../services/app_state.dart';
import '../widgets/rotary_knob.dart';
import '../widgets/vexatune_surface.dart';

/// Pro Equalizer & Spatial Controls screen:
/// - Top Output Profile Selector (Speakers, Wired, Bluetooth, Car) + Master EQ switch
/// - Sub-tab 1: 10-Band Graphic EQ (32 Hz – 16 kHz) + 15 presets + Reset
/// - Sub-tab 2: Spatial, Rotary Knobs (Bass Boost, Surround), Preamp (-6/0/+9 dB + fine), Volume, L/R Balance
class EqualizerScreen extends StatefulWidget {
  final bool embedded;
  const EqualizerScreen({super.key, this.embedded = false});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tabController;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appState = context.watch<AppState>();
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final eqEnabled = appState.eqEnabled && !appState.directBypass;
    final fallbackMsg = appState.audioHandler.eqFallbackReason;
    final bottomPadding = widget.embedded ? 36.0 : (appState.currentTrack != null ? 216.0 : 138.0);

    return NestedScrollView(
      key: const PageStorageKey<String>('eq_scroll'),
      headerSliverBuilder: (_, __) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Equalizer & DSP',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            appState.directBypass
                                ? 'Direct / Bypass EQ active'
                                : 'Per-output independent EQ profile',
                            style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: appState.eqEnabled,
                      activeColor: accent,
                      onChanged: appState.setEqEnabled,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Output Profile Selector
                VexatuneSurfaceCard(
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<OutputProfile>(
                      isExpanded: true,
                      value: appState.activeOutputProfile,
                      dropdownColor: appState.themeSettings.isLight
                          ? Colors.white
                          : const Color(0xFF181A22),
                      icon: Icon(Icons.expand_more_rounded, color: accent),
                      onChanged: (profile) {
                        if (profile != null) {
                          appState.selectOutputProfile(profile);
                        }
                      },
                      items: OutputProfile.values.map((profile) {
                        IconData icon;
                        switch (profile) {
                          case OutputProfile.speakers:
                            icon = Icons.speaker_rounded;
                            break;
                          case OutputProfile.wired:
                            icon = Icons.headphones_rounded;
                            break;
                          case OutputProfile.bluetooth:
                            icon = Icons.bluetooth_audio_rounded;
                            break;
                          case OutputProfile.car:
                            icon = Icons.directions_car_rounded;
                            break;
                        }
                        return DropdownMenuItem(
                          value: profile,
                          child: Row(
                            children: [
                              Icon(icon, size: 18, color: accent),
                              const SizedBox(width: 10),
                              Text(
                                profile.label,
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                if (fallbackMsg != null)
                  VexatuneSurfaceCard(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: Colors.amber,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            fallbackMsg,
                            style: TextStyle(
                              color: textColor.withOpacity(0.84),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 12),
                VexatuneSurfaceCard(
                  borderRadius: 14,
                  padding: const EdgeInsets.all(4),
                  child: TabBar(
                    controller: _tabController,
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: accent.withOpacity(0.24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    labelColor: accent,
                    unselectedLabelColor: textColor.withOpacity(0.65),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    tabs: const [
                      Tab(text: '10-Band Graphic EQ'),
                      Tab(text: 'Spatial & Dynamics'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        // Disable horizontal swipe inside EQ tabs so vertical/horizontal knob & slider drags never conflict
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _GraphicEqTab(
            enabled: eqEnabled,
            bottomPadding: bottomPadding,
          ),
          _SpatialDynamicsTab(
            enabled: eqEnabled,
            bottomPadding: bottomPadding,
          ),
        ],
      ),
    );
  }
}

class _GraphicEqTab extends StatelessWidget {
  final bool enabled;
  final double bottomPadding;

  const _GraphicEqTab({
    required this.enabled,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final profile = appState.currentEqProfile;
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;

    return ListView(
      key: const PageStorageKey<String>('eq_tab_graphic'),
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPadding),
      children: [
        // Presets header + Reset
        Row(
          children: [
            Expanded(
              child: Text(
                'Preset: ${profile.presetName}',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: enabled ? appState.resetEqProfile : null,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Reset'),
            ),
          ],
        ),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kEqPresets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final preset = kEqPresets[idx];
              final selected = profile.presetName == preset.name;
              return ChoiceChip(
                label: Text(preset.name),
                selected: selected,
                selectedColor: accent.withOpacity(0.28),
                onSelected: enabled
                    ? (_) => appState.applyEqPreset(preset)
                    : null,
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // 10-Band Vertical Sliders
        Opacity(
          opacity: enabled ? 1.0 : 0.45,
          child: VexatuneSurfaceCard(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
            child: SizedBox(
              height: 280,
              child: Row(
                children: List.generate(10, (i) {
                  final gain = profile.bands[i];
                  return Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${gain >= 0 ? '+' : ''}${gain.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: textColor.withOpacity(0.75),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Expanded(
                          child: RotatedBox(
                            quarterTurns: 3,
                            child: Slider(
                              min: -12.0,
                              max: 12.0,
                              value: gain.clamp(-12.0, 12.0),
                              onChanged: enabled
                                  ? (val) => appState.setEqBand(i, val)
                                  : null,
                            ),
                          ),
                        ),
                        Text(
                          kEqBandLabels[i],
                          style: TextStyle(
                            color: textColor.withOpacity(0.65),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        VexatuneSurfaceCard(
          borderRadius: 16,
          child: SwitchListTile(
            title: Text(
              'Direct / Bypass EQ',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              'Bit-clean signal path for lossless FLAC & WAV playback',
              style: TextStyle(
                color: textColor.withOpacity(0.58),
                fontSize: 12,
              ),
            ),
            value: appState.directBypass,
            activeColor: accent,
            onChanged: appState.setDirectBypass,
          ),
        ),
      ],
    );
  }
}

class _SpatialDynamicsTab extends StatefulWidget {
  final bool enabled;
  final double bottomPadding;

  const _SpatialDynamicsTab({
    required this.enabled,
    required this.bottomPadding,
  });

  @override
  State<_SpatialDynamicsTab> createState() => _SpatialDynamicsTabState();
}

class _SpatialDynamicsTabState extends State<_SpatialDynamicsTab> {
  bool _knobDragging = false;

  void _onKnobActive(bool active) {
    if (_knobDragging != active) {
      setState(() => _knobDragging = active);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    final bottomPadding = widget.bottomPadding;
    final appState = context.watch<AppState>();
    final profile = appState.currentEqProfile;
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final knobSurface = appState.themeSettings.isLight
        ? Colors.white
        : Color.lerp(appState.themeSettings.primaryColor, Colors.white, 0.08)!;

    return ListView(
      key: const PageStorageKey<String>('eq_tab_spatial'),
      physics: _knobDragging
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
      children: [
        // Rotary dials: Bass Boost & Surround Sound / Virtualizer
        VexatuneSurfaceCard(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              RotaryKnob(
                label: 'Bass Boost',
                value: profile.bassBoost / 100.0,
                valueText: '${profile.bassBoost.round()}%',
                accentColor: accent,
                surfaceColor: knobSurface,
                textColor: textColor,
                onInteractionChanged: _onKnobActive,
                onDoubleTapReset: () => appState.updateEqProfile(
                  profile.copyWith(bassBoost: 0),
                ),
                onChanged: (norm) {
                  if (!enabled) return;
                  appState.updateEqProfile(
                    profile.copyWith(bassBoost: norm * 100.0),
                  );
                },
              ),
              RotaryKnob(
                label: 'Surround /\nVirtualizer',
                value: profile.virtualizer / 100.0,
                valueText: '${profile.virtualizer.round()}%',
                accentColor: accent,
                surfaceColor: knobSurface,
                textColor: textColor,
                onInteractionChanged: _onKnobActive,
                onDoubleTapReset: () => appState.updateEqProfile(
                  profile.copyWith(virtualizer: 0),
                ),
                onChanged: (norm) {
                  if (!enabled) return;
                  appState.updateEqProfile(
                    profile.copyWith(virtualizer: norm * 100.0),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Preamp segmented selector + fine-tune slider
        VexatuneSurfaceCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Preamp',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    '${profile.preampDb >= 0 ? '+' : ''}${profile.preampDb.toStringAsFixed(1)} dB',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<PreampMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: PreampMode.headroom,
                    label: Text('Headroom\n-6 dB', textAlign: TextAlign.center),
                  ),
                  ButtonSegment(
                    value: PreampMode.off,
                    label: Text('Off\n0 dB', textAlign: TextAlign.center),
                  ),
                  ButtonSegment(
                    value: PreampMode.boost,
                    label: Text('Boost\n+9 dB', textAlign: TextAlign.center),
                  ),
                ],
                selected: {
                  profile.matchingPreampMode ?? PreampMode.off,
                },
                onSelectionChanged: enabled
                    ? (set) {
                        final mode = set.first;
                        appState.updateEqProfile(
                          profile.copyWith(preampDb: mode.db),
                        );
                      }
                    : null,
              ),
              const SizedBox(height: 8),
              Slider(
                min: -12.0,
                max: 12.0,
                value: profile.preampDb.clamp(-12.0, 12.0),
                onChanged: enabled
                    ? (v) => appState.updateEqProfile(
                          profile.copyWith(preampDb: v),
                        )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Volume slider
        VexatuneSurfaceCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Output Volume',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    '${(profile.volume * 100).round()}%',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Slider(
                min: 0.0,
                max: 1.0,
                value: profile.volume.clamp(0.0, 1.0),
                onChanged: (v) =>
                    appState.updateEqProfile(profile.copyWith(volume: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Audio Channel Balance rotary knob with live readout
        VexatuneSurfaceCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              RotaryKnob(
                label: 'Channel Balance',
                size: 110,
                centerDetent: true,
                value: (profile.balance + 1.0) / 2.0,
                valueText: 'L/R',
                accentColor: accent,
                surfaceColor: knobSurface,
                textColor: textColor,
                onInteractionChanged: _onKnobActive,
                onDoubleTapReset: () =>
                    appState.updateEqProfile(profile.copyWith(balance: 0.0)),
                onChanged: (norm) {
                  final bal = (norm * 2.0) - 1.0;
                  final snapped = bal.abs() < 0.04 ? 0.0 : bal;
                  appState.updateEqProfile(profile.copyWith(balance: snapped));
                },
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Audio Channel Balance',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Left: ${profile.leftPercent}, Right: ${profile.rightPercent}',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Double-tap dial to re-center balance.',
                      style: TextStyle(
                        color: textColor.withOpacity(0.55),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
