import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_text_styles.dart';

/// Full-screen VR scenario preview for teachers — what the website's
/// "Preview VR Scenario" button opens.
///
/// Same landscape, immersive WebView as the student's VR lab screen,
/// but strictly a preview: nothing is started, tracked, completed or
/// submitted, so a teacher can look around the scenario freely.
class TeacherVrPreviewScreen extends StatefulWidget {
  const TeacherVrPreviewScreen({
    super.key,
    required this.title,
    required this.url,
  });

  final String title;

  /// Full https URL of the VR scenario's `index.html`.
  final String url;

  @override
  State<TeacherVrPreviewScreen> createState() =>
      _TeacherVrPreviewScreenState();
}

class _TeacherVrPreviewScreenState extends State<TeacherVrPreviewScreen> {
  late final WebViewController _controller;

  int _loadingProgress = 0;
  bool _hasMainFrameError = false;
  bool _controlsVisible = true;

  @override
  void initState() {
    super.initState();

    _enterImmersiveMode();
    _configureWebView();
  }

  @override
  void dispose() {
    _restoreSystemUi();
    super.dispose();
  }

  Future<void> _enterImmersiveMode() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _restoreSystemUi() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _configureWebView() {
    final url = widget.url.trim();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel(
        'LabeXplorerBridge',
        onMessageReceived: _handleVrMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _loadingProgress = progress);
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _hasMainFrameError = false;
              _loadingProgress = 0;
            });
          },
          onPageFinished: (_) async {
            if (!mounted) return;
            setState(() => _loadingProgress = 100);
            await _injectMobileOptimisations();
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            if (error.isForMainFrame == false) return;
            setState(() => _hasMainFrameError = true);
          },
        ),
      );

    if (url.isEmpty) {
      _hasMainFrameError = true;
      return;
    }

    _loadScenario();
  }

  /// The scenario runs inside an iframe on a tiny host page, exactly like
  /// the website (`TeacherPracticalDetail.tsx`). The newer Unity builds
  /// never close themselves: pressing Quit only posts
  /// `UNITY_DISCARD_ATTEMPT` (Pause Menu -> Quit) or `UNITY_SUBMIT_RESULT`
  /// (End Practical -> Quit) to the PARENT page and waits for it to leave.
  /// That only works when the scenario really is a child frame.
  ///
  /// Only messages from the scenario's own iframe and exact origin are
  /// trusted, and only those two are forwarded to the app.
  void _loadScenario() {
    final url = widget.url.trim();

    if (url.isEmpty) return;

    final uri = Uri.parse(url);
    final origin = uri.hasAuthority ? uri.origin : null;

    final html = '''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<style>
  html, body { margin: 0; padding: 0; height: 100%; background: #000; overflow: hidden; }
  iframe { display: block; width: 100%; height: 100%; border: 0; background: #000; }
</style>
</head>
<body>
<iframe id="unity" allow="fullscreen" scrolling="no"></iframe>
<script>
(function () {
  var url = ${jsonEncode(url)};
  var frame = document.getElementById('unity');
  var unityOrigin = new URL(url, window.location.href).origin;

  function fit() {
    try {
      var d = frame.contentDocument;
      if (!d) return;
      d.documentElement.style.overflow = 'hidden';
      if (d.body) {
        d.body.style.margin = '0';
        d.body.style.padding = '0';
        d.body.style.overflow = 'hidden';
        d.body.style.backgroundColor = '#000000';
      }
      var canvas = d.querySelector('canvas');
      if (canvas) {
        canvas.style.width = '100vw';
        canvas.style.height = '100vh';
        canvas.style.display = 'block';
        canvas.style.touchAction = 'none';
      }
      var container = d.querySelector('#unity-container');
      if (container) {
        container.style.width = '100vw';
        container.style.height = '100vh';
        container.style.position = 'fixed';
        container.style.inset = '0';
      }
    } catch (e) {}
  }

  frame.addEventListener('load', fit);
  frame.src = url;

  window.addEventListener('message', function (event) {
    if (event.origin !== unityOrigin) return;
    if (event.source !== frame.contentWindow) return;

    var data = event.data;
    if (!data || typeof data !== 'object') return;

    if (data.type === 'UNITY_SUBMIT_RESULT' || data.type === 'UNITY_DISCARD_ATTEMPT') {
      LabeXplorerBridge.postMessage(JSON.stringify(data));
    }
  });
})();
</script>
</body>
</html>''';

    _controller.loadHtmlString(html, baseUrl: origin);
  }

  /// Makes the Unity canvas fill the screen, same tweaks as the student
  /// VR screen.
  Future<void> _injectMobileOptimisations() async {
    await _controller.runJavaScript('''
      (() => {
        document.documentElement.style.overflow = 'hidden';
        document.body.style.margin = '0';
        document.body.style.padding = '0';
        document.body.style.overflow = 'hidden';
        document.body.style.backgroundColor = '#000000';

        const canvas = document.querySelector('canvas');

        if (canvas) {
          canvas.style.width = '100vw';
          canvas.style.height = '100vh';
          canvas.style.display = 'block';
          canvas.style.touchAction = 'none';
        }

        const container = document.querySelector('#unity-container');

        if (container) {
          container.style.width = '100vw';
          container.style.height = '100vh';
          container.style.position = 'fixed';
          container.style.inset = '0';
        }
      })();
    ''');
  }

  /// Quit inside the scenario closes the preview (website: the teacher
  /// viewer simply closes — nothing is saved for a preview). The scenario
  /// can also ask the app to hide / show its own controls.
  void _handleVrMessage(JavaScriptMessage message) {
    final raw = message.message.trim();

    if (raw.startsWith('{')) {
      try {
        final decoded = jsonDecode(raw);
        final type = decoded is Map ? decoded['type'] : null;

        if (type == 'UNITY_DISCARD_ATTEMPT' || type == 'UNITY_SUBMIT_RESULT') {
          if (mounted) Navigator.of(context).maybePop();
          return;
        }
      } catch (_) {
        // Not JSON — fall through to the plain-text messages below.
      }
    }

    switch (raw.toUpperCase()) {
      case 'HIDE_CONTROLS':
        if (mounted) setState(() => _controlsVisible = false);
        break;
      case 'SHOW_CONTROLS':
        if (mounted) setState(() => _controlsVisible = true);
        break;
    }
  }

  void _reload() {
    setState(() {
      _hasMainFrameError = false;
      _loadingProgress = 0;
    });

    _loadScenario();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: _hasMainFrameError
                ? _PreviewErrorView(
              onRetry: _reload,
              onClose: () => Navigator.of(context).maybePop(),
            )
                : WebViewWidget(controller: _controller),
          ),
          if (_loadingProgress < 100 && !_hasMainFrameError)
            Positioned.fill(
              child: _LoadingOverlay(
                progress: _loadingProgress,
                title: widget.title,
              ),
            ),
          if (_controlsVisible && _loadingProgress >= 100)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: SafeArea(
                child: _TopControls(
                  title: widget.title,
                  onClose: () => Navigator.of(context).maybePop(),
                  onReload: _reload,
                  onHide: () => setState(() => _controlsVisible = false),
                ),
              ),
            ),
          if (!_controlsVisible)
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                child: IconButton.filledTonal(
                  tooltip: 'Show controls',
                  onPressed: () => setState(() => _controlsVisible = true),
                  icon: const Icon(Icons.fullscreen_exit_rounded),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TopControls extends StatelessWidget {
  const _TopControls({
    required this.title,
    required this.onClose,
    required this.onReload,
    required this.onHide,
  });

  final String title;
  final VoidCallback onClose;
  final VoidCallback onReload;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.70),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Close preview',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Reload',
            onPressed: onReload,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Hide controls',
            onPressed: onHide,
            icon: const Icon(Icons.fullscreen_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay({required this.progress, required this.title});

  final int progress;
  final String title;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF070B17),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.view_in_ar_rounded,
                  size: 44,
                  color: Color(0xFF34D399),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingSmall.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Loading VR preview...',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress <= 0 ? null : progress / 100,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    valueColor: const AlwaysStoppedAnimation(
                      Color(0xFF34D399),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewErrorView extends StatelessWidget {
  const _PreviewErrorView({required this.onRetry, required this.onClose});

  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF070B17),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 44,
                color: Color(0xFFF87171),
              ),
              const SizedBox(height: 14),
              Text(
                'Unable to load the VR preview',
                textAlign: TextAlign.center,
                style: AppTextStyles.headingSmall.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: onClose,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Text('Close'),
                  ),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
