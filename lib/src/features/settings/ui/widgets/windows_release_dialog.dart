import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/app_links.dart';

class WindowsReleaseDialog extends ConsumerStatefulWidget {
  const WindowsReleaseDialog({super.key});

  @override
  ConsumerState<WindowsReleaseDialog> createState() =>
      _WindowsReleaseDialogState();
}

class _WindowsReleaseDialogState extends ConsumerState<WindowsReleaseDialog> {
  bool _busy = false;
  String? _notice;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final release = ref.watch(windowsReleaseProvider);
    return AlertDialog(
      scrollable: true,
      title: Text(strings.windowsVersion),
      content: release.when(
        skipLoadingOnRefresh: false,
        loading: () => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.windowsChecking),
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
        ),
        error: (_, __) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.windowsCheckFailed),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => ref.invalidate(windowsReleaseProvider),
              child: Text(strings.retry),
            ),
          ],
        ),
        data: (link) => link == null
            ? Text(strings.windowsNotAvailable)
            : _available(strings, link),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.windowClose),
        ),
      ],
    );
  }

  Widget _available(AppStrings strings, Uri link) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings.windowsAvailable),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : () => _useLink(link, copy: true),
          child: Text(strings.copyReleaseLink, textAlign: TextAlign.center),
        ),
        TextButton(
          onPressed: _busy ? null : () => _useLink(link, copy: false),
          child: Text(strings.openRelease, textAlign: TextAlign.center),
        ),
        if (_notice case final notice?)
          Semantics(liveRegion: true, child: Text(notice)),
      ],
    );
  }

  Future<void> _useLink(Uri link, {required bool copy}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    final links = ref.read(appLinksProvider);
    final success = await (copy ? links.copy(link) : links.open(link));
    if (!mounted) return;
    final strings = AppStrings.of(context);
    setState(() {
      _busy = false;
      _notice = switch ((copy, success)) {
        (true, true) => strings.releaseLinkCopied,
        (true, false) => strings.copyLinkFailed,
        (false, false) => strings.openLinkFailed,
        (false, true) => null,
      };
    });
  }
}
