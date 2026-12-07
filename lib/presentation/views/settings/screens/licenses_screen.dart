import 'package:conquest/presentation/views/shared_widgets/page_header.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class _Package {
  final String name;
  final List<LicenseEntry> entries;
  const _Package(this.name, this.entries);
}

Future<List<_Package>> _loadPackages() async {
  final map = <String, List<LicenseEntry>>{};
  await for (final entry in LicenseRegistry.licenses) {
    for (final name in entry.packages) {
      map.putIfAbsent(name, () => []).add(entry);
    }
  }
  final list = map.entries.map((e) => _Package(e.key, e.value)).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return list;
}

class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late final Future<List<_Package>> _future = _loadPackages();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.75);
    final border = scheme.onSurface.withValues(alpha: 0.5);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            children: [
              const AppPageHeader(title: 'licenses'),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search packages',
                  hintStyle: TextStyle(fontSize: 14, color: muted),
                  prefixIcon: Icon(Icons.search, color: muted),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: scheme.onSurface),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<List<_Package>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(
                        child: CupertinoActivityIndicator(radius: 12),
                      );
                    }
                    final all = snap.data ?? const <_Package>[];
                    final shown = _query.isEmpty
                        ? all
                        : all
                              .where(
                                (p) => p.name.toLowerCase().contains(
                                  _query.toLowerCase(),
                                ),
                              )
                              .toList();

                    if (shown.isEmpty) {
                      return Center(
                        child: Text(
                          'No packages found',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              '${shown.length} packages',
                              style: TextStyle(fontSize: 10, color: muted),
                            ),
                          ),
                        ),
                        Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.only(bottom: 20),
                            itemCount: shown.length,
                            separatorBuilder: (_, _) =>
                                Divider(height: 0.5, color: border),
                            itemBuilder: (context, i) {
                              final p = shown[i];
                              return InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => _LicenseDetail(package: p),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    12,
                                    4,
                                    12,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.name,
                                              style: const TextStyle(
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              p.entries.length == 1
                                                  ? '1 license'
                                                  : '${p.entries.length} licenses',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SvgPicture.asset(
                                        'assets/icons/nav_right.svg',
                                        colorFilter: ColorFilter.mode(
                                          muted,
                                          BlendMode.srcIn,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LicenseDetail extends StatelessWidget {
  final _Package package;
  const _LicenseDetail({required this.package});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.75);
    final border = scheme.onSurface.withValues(alpha: 0.5);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            children: [
              AppPageHeader(title: package.name, font: 12),
              const SizedBox(height: 16),
              Expanded(
                child: SelectionArea(
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: package.entries.length,
                    separatorBuilder: (_, _) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Divider(height: 0.5, color: border),
                    ),
                    itemBuilder: (_, i) {
                      final paragraphs = package.entries[i].paragraphs.toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final p in paragraphs)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: 8,
                                left: p.indent > 0 ? p.indent * 12.0 : 0,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: Text(
                                  p.text,
                                  textAlign:
                                      p.indent ==
                                          LicenseParagraph.centeredIndent
                                      ? TextAlign.center
                                      : TextAlign.start,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: muted,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
