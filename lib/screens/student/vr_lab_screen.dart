import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/student_practical.dart';
import '../../models/vr_scenario.dart';
import '../../repositories/practical_repository.dart';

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

  late final WebViewController _controller;

  int _loadingProgress = 0;
  bool _hasPageError = false;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();

    final resolvedUrl = widget.scenario.resolvedUrl.trim();

    _controller = WebViewController()
      ..setJavaScriptMode(
        JavaScriptMode.unrestricted,
      )
      ..setBackgroundColor(
        AppColors.background,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) {
              return;
            }

            setState(() {
              _loadingProgress = progress;
            });
          },
          onPageStarted: (_) {
            if (!mounted) {
              return;
            }

            setState(() {
              _hasPageError = false;
              _loadingProgress = 0;
            });
          },
          onPageFinished: (_) {
            if (!mounted) {
              return;
            }

            setState(() {
              _loadingProgress = 100;
            });
          },
          onWebResourceError: (error) {
            if (!mounted) {
              return;
            }

            if (error.isForMainFrame == false) {
              return;
            }

            setState(() {
              _hasPageError = true;
            });
          },
        ),
      );

    if (resolvedUrl.isEmpty) {
      _hasPageError = true;
    } else {
      _controller.loadRequest(
        Uri.parse(resolvedUrl),
      );
    }
  }

  void _reloadPage() {
    final resolvedUrl = widget.scenario.resolvedUrl.trim();

    if (resolvedUrl.isEmpty) {
      setState(() {
        _hasPageError = true;
      });
      return;
    }

    setState(() {
      _hasPageError = false;
      _loadingProgress = 0;
    });

    _controller.loadRequest(
      Uri.parse(resolvedUrl),
    );
  }

  Future<void> _completePractical() async {
    if (_isCompleting || widget.practical.isCompleted) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Complete practical?',
          ),
          content: const Text(
            'Confirm that you have finished the virtual experiment.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Complete'),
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

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Practical completed successfully.',
          ),
        ),
      );

      Navigator.of(context).popUntil(
            (route) => route.isFirst,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString(),
          ),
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

  @override
  Widget build(BuildContext context) {
    final scenarioTitle = widget.scenario.title.trim().isEmpty
        ? 'Virtual Experiment'
        : widget.scenario.title;

    return Scaffold(
      appBar: AppBar(
        title: Text(scenarioTitle),
        actions: [
          IconButton(
            tooltip: 'Reload',
            onPressed: _reloadPage,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
        bottom: _loadingProgress < 100 && !_hasPageError
            ? PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: _loadingProgress / 100,
          ),
        )
            : null,
      ),
      body: _hasPageError
          ? _VrErrorView(
        onRetry: _reloadPage,
      )
          : WebViewWidget(
        controller: _controller,
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(
            AppSpacing.screenPadding,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(
                color: AppColors.border,
              ),
            ),
          ),
          child: ElevatedButton.icon(
            onPressed: widget.practical.isCompleted || _isCompleting
                ? null
                : _completePractical,
            icon: _isCompleting
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.2,
              ),
            )
                : const Icon(
              Icons.check_circle_outline_rounded,
            ),
            label: Text(
              widget.practical.isCompleted
                  ? 'Practical Completed'
                  : 'Complete Practical',
            ),
          ),
        ),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(
          AppSpacing.screenPadding,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.public_off_rounded,
              size: 60,
              color: AppColors.error,
            ),
            const SizedBox(height: 18),
            const Text(
              'Unable to load experiment',
              style: AppTextStyles.headingMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your internet connection and try again.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text(
                'Try Again',
              ),
            ),
          ],
        ),
      ),
    );
  }
}