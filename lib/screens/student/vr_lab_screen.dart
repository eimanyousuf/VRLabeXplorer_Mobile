import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/practical_result.dart';
import '../../models/student_practical.dart';
import '../../models/vr_scenario.dart';
import '../../repositories/practical_repository.dart';
import '../../services/practical_results_service.dart';

class VrLabScreen extends StatefulWidget {
  const VrLabScreen({
    super.key,
    required this.practical,
    required this.scenario,
  });

  final StudentPractical practical;
  final VrScenario scenario;

  @override
  State<VrLabScreen> createState() => _VrLabScreenState();
}

class _VrLabScreenState extends State<VrLabScreen> {
  final PracticalRepository _repository = PracticalRepository();
  final PracticalResultsService _resultsService = PracticalResultsService();

  late final WebViewController _controller;

  int _loadingProgress = 0;

  bool _hasMainFrameError = false;
  bool _labFinished = false;
  bool _isCompleting = false;
  bool _controlsVisible = true;

  /// True while the result Unity reported is being saved.
  bool _isSaving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();

    _enterImmersiveMode();
    _configureWebView();
  }

  Future<void> _enterImmersiveMode() async {
    await SystemChrome.setPreferredOrientations(
      const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    );

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
  }

  Future<void> _restoreSystemUi() async {
    await SystemChrome.setPreferredOrientations(
      const [
        DeviceOrientation.portraitUp,
      ],
    );

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );
  }

  void _configureWebView() {
    final url = widget.scenario.resolvedUrl.trim();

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

            setState(() {
              _loadingProgress = progress;
            });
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

            setState(() {
              _loadingProgress = 100;
            });

            await _injectMobileOptimisations();
          },
          onWebResourceError: (error) {
            if (!mounted) return;

            if (error.isForMainFrame == false) {
              return;
            }

            setState(() {
              _hasMainFrameError = true;
            });
          },
        ),
      );

    if (url.isEmpty) {
      _hasMainFrameError = true;
      return;
    }

    _loadScenario();
  }

  /// The VR scenario runs inside an iframe on a tiny host page — exactly
  /// how the website's `UnityPractical.tsx` runs it. Unity reports the
  /// student's result with `window.parent.postMessage(...)`, which only
  /// reaches a listener when the scenario really is a child frame.
  ///
  /// Like the website, only messages from the scenario's own iframe and
  /// exact origin are trusted, and only the two result messages are
  /// forwarded to the app (through the LabeXplorerBridge channel).
  void _loadScenario() {
    final url = widget.scenario.resolvedUrl.trim();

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

  // App -> Unity (e.g. WEBSITE_SAVE_FAILED so Quit can be pressed again).
  window.__toUnity = function (message) {
    try { frame.contentWindow.postMessage(message, unityOrigin); } catch (e) {}
  };
})();
</script>
</body>
</html>''';

    _controller.loadHtmlString(html, baseUrl: origin);
  }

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

        const container =
            document.querySelector('#unity-container');

        if (container) {
          container.style.width = '100vw';
          container.style.height = '100vh';
          container.style.position = 'fixed';
          container.style.inset = '0';
        }
      })();
    ''');
  }

  void _handleVrMessage(JavaScriptMessage message) {
    // The website's protocol: Unity sends a JSON object —
    // UNITY_SUBMIT_RESULT (End Practical -> Quit) or
    // UNITY_DISCARD_ATTEMPT (Pause Menu -> Quit).
    if (_handleUnityMessage(message.message)) {
      return;
    }

    final value = message.message.trim().toUpperCase();

    switch (value) {
      case 'LAB_COMPLETED':
      case 'PRACTICAL_COMPLETED':
      case 'EXPERIMENT_COMPLETED':
        _unlockCompletion();
        break;

      case 'HIDE_CONTROLS':
        if (mounted) {
          setState(() {
            _controlsVisible = false;
          });
        }
        break;

      case 'SHOW_CONTROLS':
        if (mounted) {
          setState(() {
            _controlsVisible = true;
          });
        }
        break;
    }
  }

  /// Returns true when [raw] was one of the two Unity result messages.
  bool _handleUnityMessage(String raw) {
    final trimmed = raw.trim();

    if (!trimmed.startsWith('{')) return false;

    Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      return false;
    }

    if (decoded is! Map) return false;

    switch (decoded['type']) {
      case 'UNITY_DISCARD_ATTEMPT':
      // Pause Menu -> Quit: nothing is saved, the previous best stays.
        if (!_isSaving && mounted) {
          Navigator.of(context).pop();
        }
        return true;

      case 'UNITY_SUBMIT_RESULT':
        _saveUnityResult(decoded['payload']);
        return true;
    }

    return false;
  }

  /// End Practical -> Quit: save first, leave only after a successful
  /// save (website: `UnityPractical.tsx` + `submitPracticalResult`).
  Future<void> _saveUnityResult(Object? payload) async {
    if (_isSaving) return; // duplicate-submit guard

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      if (payload is! Map) {
        throw const PracticalResultException(
          'Invalid result received from the practical.',
        );
      }

      final result = PracticalResult.fromJson(
        Map<String, dynamic>.from(payload),
      );

      final saved = await _resultsService.submit(
        practicalId: widget.practical.practicalId,
        result: result,
        unityUrl: widget.scenario.resolvedUrl,
      );

      if (!mounted) return;

      HapticFeedback.mediumImpact();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Result saved — Best: ${saved.bestScore}/${saved.maxScore}',
          ),
        ),
      );

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      final message = error is FormatException
          ? error.message
          : error.toString();

      setState(() {
        _isSaving = false;
        _saveError = message;
      });

      // Tell Unity so the student can press Quit again.
      _controller.runJavaScript(
        'window.__toUnity(${jsonEncode({
          'type': 'WEBSITE_SAVE_FAILED',
          'message': message,
        })});',
      );
    }
  }

  void _unlockCompletion() {
    if (!mounted || _labFinished) {
      return;
    }

    setState(() {
      _labFinished = true;
      _controlsVisible = true;
    });

    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Experiment finished. You can now submit the practical.',
        ),
      ),
    );
  }

  Future<void> _submitCompletedPractical() async {
    if (!_labFinished || _isCompleting) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.verified_rounded,
            color: AppColors.success,
            size: 34,
          ),
          title: const Text('Submit practical?'),
          content: const Text(
            'The VR experiment has reported successful completion. '
                'Submit this result to LabeXplorer?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Not yet'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              icon: const Icon(Icons.check_rounded),
              label: const Text('Submit'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isCompleting = true;
    });

    try {
      await _repository.completePractical(
        widget.practical,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Practical submitted successfully.',
          ),
        ),
      );

      Navigator.of(context).popUntil(
            (route) => route.isFirst,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCompleting = false;
        });
      }
    }
  }

  void _reloadLab() {
    setState(() {
      _hasMainFrameError = false;
      _loadingProgress = 0;
      _labFinished = false;
    });

    _loadScenario();
  }

  Future<void> _closeLab() async {
    final shouldClose = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Exit experiment?'),
          content: const Text(
            'Your current VR progress may not be saved.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Continue lab'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Exit'),
            ),
          ],
        );
      },
    );

    if (shouldClose == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _restoreSystemUi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.scenario.title.trim().isEmpty
        ? widget.practical.practicalTitle
        : widget.scenario.title;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _closeLab();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: _hasMainFrameError
                  ? _VrErrorView(
                onRetry: _reloadLab,
              )
                  : WebViewWidget(
                controller: _controller,
              ),
            ),

            if (_loadingProgress < 100 &&
                !_hasMainFrameError)
              Positioned.fill(
                child: _LoadingOverlay(
                  progress: _loadingProgress,
                  title: title,
                ),
              ),

            if (_controlsVisible &&
                _loadingProgress >= 100)
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: SafeArea(
                  child: _VrTopControls(
                    title: title,
                    onClose: _closeLab,
                    onReload: _reloadLab,
                    onHide: () {
                      setState(() {
                        _controlsVisible = false;
                      });
                    },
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
                    onPressed: () {
                      setState(() {
                        _controlsVisible = true;
                      });
                    },
                    icon: const Icon(
                      Icons.fullscreen_exit_rounded,
                    ),
                  ),
                ),
              ),

            if (_saveError != null)
              Positioned(
                left: 18,
                right: 18,
                top: 18,
                child: SafeArea(
                  child: Material(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$_saveError — Try End Practical → Quit again.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _saveError = null;
                              });
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            if (_isSaving)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.55),
                  child: const Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 14),
                        Text(
                          'Saving your result...',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (_labFinished)
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: SafeArea(
                  child: _CompletionPanel(
                    isSubmitting: _isCompleting,
                    onSubmit: _submitCompletedPractical,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VrTopControls extends StatelessWidget {
  const _VrTopControls({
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
      padding: const EdgeInsets.symmetric(
        horizontal: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.70),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Exit',
            onPressed: onClose,
            icon: const Icon(
              Icons.close_rounded,
              color: Colors.white,
            ),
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
            icon: const Icon(
              Icons.refresh_rounded,
              color: Colors.white,
            ),
          ),
          IconButton(
            tooltip: 'Hide controls',
            onPressed: onHide,
            icon: const Icon(
              Icons.fullscreen_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay({
    required this.progress,
    required this.title,
  });

  final int progress;
  final String title;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF070B17),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(
            AppSpacing.screenPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(
                    alpha: 0.16,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.view_in_ar_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingMedium.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Preparing virtual laboratory...',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 230,
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '$progress%',
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletionPanel extends StatelessWidget {
  const _CompletionPanel({
    required this.isSubmitting,
    required this.onSubmit,
  });

  final bool isSubmitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF10182B)
            .withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.success.withValues(
            alpha: 0.45,
          ),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(
                alpha: 0.16,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: AppColors.success,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Experiment completed',
              style: AppTextStyles.bodyLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FilledButton(
            onPressed:
            isSubmitting ? null : onSubmit,
            child: isSubmitting
                ? const SizedBox(
              width: 19,
              height: 19,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.2,
              ),
            )
                : const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

class _VrErrorView extends StatelessWidget {
  const _VrErrorView({
    required this.onRetry,
  });

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF070B17),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(
            AppSpacing.screenPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.public_off_rounded,
                size: 62,
                color: AppColors.error,
              ),
              const SizedBox(height: 18),
              Text(
                'Unable to load experiment',
                style: AppTextStyles.headingMedium.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Check your internet connection and try again.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(
                  Icons.refresh_rounded,
                ),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
