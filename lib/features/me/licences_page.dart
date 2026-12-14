import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_info.dart';
import '../../app/theme/mm_colors.dart';
import '../../ui/mm_logo.dart';
import '../../ui/mm_text_field.dart';
import '../../ui/sky_header.dart';

/// Where the licence texts come from. The app's own registry, except in tests.
final licenceSourceProvider = Provider<Stream<LicenseEntry>>(
  (ref) => LicenseRegistry.licenses,
);

/// One library and every licence text it ships with.
@immutable
class PackageLicence {
  const PackageLicence({
    required this.name,
    required this.texts,
    required this.kinds,
  });

  final String name;
  final List<List<LicenseParagraph>> texts;

  /// Short names such as "MIT" or "BSD", sorted.
  final List<String> kinds;

  /// What shows beside the name.
  String get kindLabel {
    if (kinds.isEmpty) return 'Other';
    if (kinds.length <= 2) return kinds.join(' · ');
    return 'Several';
  }
}

/// A short name for the licence a text is, by its well-known wording.
String licenceKind(String text) {
  final t = text.toLowerCase();
  if (t.contains('apache license')) return 'Apache 2.0';
  if (t.contains('mozilla public license')) return 'MPL 2.0';
  if (t.contains('gnu lesser general public')) return 'LGPL';
  if (t.contains('gnu general public')) return 'GPL';
  if (t.contains('redistribution and use in source and binary forms')) {
    return 'BSD';
  }
  if (t.contains('permission is hereby granted, free of charge')) return 'MIT';
  if (t.contains('permission to use, copy, modify, and/or distribute')) {
    return 'ISC';
  }
  if (t.contains('this is free and unencumbered software')) return 'Unlicense';
  return 'Other';
}

/// Gathers the registry into one entry per library, sorted by name.
Future<List<PackageLicence>> collectLicences(Stream<LicenseEntry> source) async {
  final byName = <String, List<List<LicenseParagraph>>>{};
  await for (final entry in source) {
    final paragraphs = entry.paragraphs.toList();
    for (final name in entry.packages) {
      byName.putIfAbsent(name, () => []).add(paragraphs);
    }
  }
  final all = [
    for (final e in byName.entries)
      PackageLicence(
        name: e.key,
        texts: e.value,
        kinds:
            {
              for (final p in e.value)
                licenceKind(p.map((x) => x.text).join(' ')),
            }.toList()..sort(),
      ),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return all;
}

final packageLicencesProvider = FutureProvider<List<PackageLicence>>(
  (ref) => collectLicences(ref.watch(licenceSourceProvider)),
);

/// The libraries MindMate is built on, and the licence each one allows it
/// under.
class LicencesPage extends ConsumerStatefulWidget {
  const LicencesPage({super.key});

  @override
  ConsumerState<LicencesPage> createState() => _LicencesPageState();
}

class _LicencesPageState extends ConsumerState<LicencesPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final async = ref.watch(packageLicencesProvider);
    return Scaffold(
      body: Column(
        children: [
          SkyHeader(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        'Open-source licences',
                        style: text.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Row(
                    children: [
                      const MmLogo(size: 44),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'MindMate',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Version $appVersion · built with Flutter',
                              style: TextStyle(fontSize: 13, color: c.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'The licence list could not be loaded.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.muted),
                  ),
                ),
              ),
              data: (all) => _Body(all: all, search: _search),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body({required this.all, required this.search});

  final List<PackageLicence> all;
  final TextEditingController search;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final all = widget.all;
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final p in all)
        if (q.isEmpty || p.name.toLowerCase().contains(q)) p,
    ];
    final counts = <String, int>{};
    for (final p in all) {
      for (final k in p.kinds) {
        counts[k] = (counts[k] ?? 0) + 1;
      }
    }
    final top = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(
                'MindMate is built on the work of many people who chose to '
                'share it. Each library below keeps its own licence, and '
                'the full text is one tap away.',
                style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Chip('${all.length} libraries', strong: true),
                  for (final e in top.take(4)) _Chip('${e.key} · ${e.value}'),
                ],
              ),
              const SizedBox(height: 18),
              MmTextField(
                label: 'Find a library',
                hint: 'Type a name',
                controller: widget.search,
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 16),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No library has that name.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.faint),
                  ),
                ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          sliver: SliverList.builder(
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final p = shown[i];
              final first = i == 0;
              final last = i == shown.length - 1;
              return Material(
                color: c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(first ? 18 : 0),
                    bottom: Radius.circular(last ? 18 : 0),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('licence-${p.name}'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LicenceDetailPage(licence: p),
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: last
                          ? null
                          : Border(bottom: BorderSide(color: c.line)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            p.kindLabel,
                            style: TextStyle(fontSize: 12.5, color: c.faint),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: c.faint,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {this.strong = false});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: strong ? c.accent.withValues(alpha: 0.16) : c.surface2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: strong ? c.accent : c.muted,
        ),
      ),
    );
  }
}

/// The full licence text of one library.
class LicenceDetailPage extends StatelessWidget {
  const LicenceDetailPage({super.key, required this.licence});

  final PackageLicence licence;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final text = Theme.of(context).textTheme;
    final many = licence.texts.length > 1;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 32),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                Expanded(child: Text(licence.name, style: text.titleLarge)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 0, 4),
              child: Text(
                many
                    ? '${licence.texts.length} licence texts · '
                        '${licence.kindLabel}'
                    : licence.kindLabel,
                style: TextStyle(fontSize: 13, color: c.faint),
              ),
            ),
            for (var n = 0; n < licence.texts.length; n++) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 0, 0),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (many)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            'Licence ${n + 1} of ${licence.texts.length}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: c.accent,
                            ),
                          ),
                        ),
                      for (final para in licence.texts[n])
                        Padding(
                          padding: EdgeInsets.only(
                            left: para.indent > 0 ? para.indent * 10.0 : 0,
                            bottom: 8,
                          ),
                          child: Text(
                            para.text,
                            textAlign: para.indent == LicenseParagraph.centeredIndent
                                ? TextAlign.center
                                : TextAlign.start,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: c.muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
