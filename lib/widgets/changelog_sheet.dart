import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/changelog.dart';
import '../services/app_state.dart';

Future<void> showChangelogSheet(
  BuildContext context, {
  int? highlightBuild,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ChangelogSheet(highlightBuild: highlightBuild),
  );
}

class _ChangelogSheet extends StatelessWidget {
  final int? highlightBuild;

  const _ChangelogSheet({this.highlightBuild});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = appState.themeSettings;
    final accent = appState.effectiveAccent;
    final textColor = theme.textColor;
    final muted = theme.mutedTextColor;
    final isLight = theme.isLight;
    final surfaceColor = isLight
        ? const Color(0xFFF6F7FA)
        : Color.lerp(theme.primaryColor, Colors.black, 0.25) ??
            const Color(0xFF14161A);

    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (ctx, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(
                color: textColor.withOpacity(isLight ? 0.08 : 0.12),
                width: 0.8,
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: textColor.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.new_releases_rounded,
                          color: accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              highlightBuild != null
                                  ? 'What\'s New in v$kAppVersion'
                                  : 'Changelog',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              'Update history • $kAppVersionLabel',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: muted),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: textColor.withOpacity(0.10)),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    itemCount: kChangelog.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, index) {
                      final entry = kChangelog[index];
                      final isLatest = index == 0;
                      final isHighlighted = highlightBuild == entry.build;
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: textColor.withOpacity(
                            isHighlighted ? 0.08 : (isLight ? 0.04 : 0.05),
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isHighlighted
                                ? accent.withOpacity(0.55)
                                : textColor.withOpacity(0.08),
                            width: isHighlighted ? 1.2 : 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  entry.versionLabel,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (isLatest) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withOpacity(0.20),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'LATEST',
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  entry.date,
                                  style: TextStyle(color: muted, fontSize: 11.5),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.summary,
                              style: TextStyle(
                                color: textColor.withOpacity(0.76),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...entry.items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _TagBadge(
                                      tag: item.tag,
                                      accent: accent,
                                      isLight: isLight,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item.text,
                                        style: TextStyle(
                                          color: textColor.withOpacity(0.86),
                                          fontSize: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: isLight ? Colors.white : Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Got it',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TagBadge extends StatelessWidget {
  final ChangelogTag tag;
  final Color accent;
  final bool isLight;

  const _TagBadge({
    required this.tag,
    required this.accent,
    required this.isLight,
  });

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (tag) {
      ChangelogTag.added => ('NEW', accent),
      ChangelogTag.improved => (
          'UPD',
          isLight ? const Color(0xFF2563EB) : const Color(0xFF60A5FA),
        ),
      ChangelogTag.fixed => (
          'FIX',
          isLight ? const Color(0xFFD97706) : const Color(0xFFFBBF24),
        ),
    };

    return Container(
      width: 36,
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(vertical: 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
