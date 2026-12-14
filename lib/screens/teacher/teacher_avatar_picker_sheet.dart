import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/avatar_builder.dart';

/// Teacher Portal copy of the Student Portal's avatar sheet (same tabs,
/// same behavior, teacher accent colors).
///
/// Website-matching "Change profile picture" sheet — mirrors
/// `AvatarPickerDialog` from the website's Avatarpicker.tsx: a live
/// preview up top, a Build avatar / Upload photo / Google photo tab
/// switcher, and (on the Build avatar tab) a "Shuffle everything"
/// action followed by one row per category. Shown as a tall modal
/// bottom sheet rather than a centered dialog, matching this app's
/// existing bottom-sheet UI vocabulary for changing the avatar.
///
/// The legacy preset grid and the old "Remove photo" action are
/// intentionally gone here — the website's current picker doesn't
/// offer either any more. Presets saved before this update still
/// render correctly elsewhere (the profile header), they're just no
/// longer offered as a new choice.
Future<void> showTeacherAvatarPickerSheet({
  required BuildContext context,
  required String initials,
  required String? currentAvatarUrl,
  required AvatarConfig? currentBuilderConfig,
  required String? googlePhotoUrl,
  required Future<void> Function(String url) onSaveAvatarUrl,
  required Future<void> Function() onUploadPhoto,
  required Future<void> Function()? onUseGooglePhoto,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _AvatarPickerSheet(
        initials: initials,
        currentAvatarUrl: currentAvatarUrl,
        currentBuilderConfig: currentBuilderConfig,
        googlePhotoUrl: googlePhotoUrl,
        onSaveAvatarUrl: onSaveAvatarUrl,
        onUploadPhoto: onUploadPhoto,
        onUseGooglePhoto: onUseGooglePhoto,
      );
    },
  );
}

enum _PickerTab { build, upload, google }

class _AvatarPickerSheet extends StatefulWidget {
  const _AvatarPickerSheet({
    required this.initials,
    required this.currentAvatarUrl,
    required this.currentBuilderConfig,
    required this.googlePhotoUrl,
    required this.onSaveAvatarUrl,
    required this.onUploadPhoto,
    required this.onUseGooglePhoto,
  });

  final String initials;
  final String? currentAvatarUrl;
  final AvatarConfig? currentBuilderConfig;
  final String? googlePhotoUrl;
  final Future<void> Function(String url) onSaveAvatarUrl;
  final Future<void> Function() onUploadPhoto;
  final Future<void> Function()? onUseGooglePhoto;

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  late _PickerTab _tab;
  late AvatarConfig _config;
  bool _isBusy = false;

  bool get _showGoogleTab => widget.onUseGooglePhoto != null;

  @override
  void initState() {
    super.initState();
    // Always opens on the Build avatar tab, seeded from whatever the
    // teacher already has saved — same default as the website.
    _tab = _PickerTab.build;
    _config = widget.currentBuilderConfig ?? AvatarConfig.fallback;
  }

  void _shuffle() {
    setState(() {
      _config = randomAvatarConfig();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
    });
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxSheetHeight = MediaQuery.of(context).size.height * 0.88;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          margin: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxHeight: maxSheetHeight),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(28),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Change profile picture',
                  style: AppTextStyles.headingSmall.copyWith(
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Build a custom avatar, upload a photo, or pick a '
                      'saved one — saved instantly, no extra setup needed.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),

                Center(
                  child: _tab == _PickerTab.build
                      ? CharacterAvatarWidget(config: _config, size: 92)
                      : _AvatarPreviewCircle(
                    size: 92,
                    initials: widget.initials,
                    imageUrl: _tab == _PickerTab.google
                        ? widget.googlePhotoUrl
                        : widget.currentAvatarUrl,
                  ),
                ),

                const SizedBox(height: 18),

                _TabSwitcher(
                  value: _tab,
                  showGoogleTab: _showGoogleTab,
                  onChanged: (tab) => setState(() => _tab = tab),
                ),

                const SizedBox(height: 14),

                switch (_tab) {
                  _PickerTab.build => _BuildAvatarTab(
                    config: _config,
                    isBusy: _isBusy,
                    onShuffle: _shuffle,
                    onConfigChanged: (config) =>
                        setState(() => _config = config),
                    onSave: () => _run(
                          () => widget.onSaveAvatarUrl(
                        _config.toAvatarUrl(),
                      ),
                    ),
                  ),
                  _PickerTab.upload => _SingleActionTab(
                    isBusy: _isBusy,
                    icon: Icons.photo_library_outlined,
                    idleLabel: 'Choose a Photo',
                    busyLabel: 'Uploading...',
                    onPressed: () => _run(widget.onUploadPhoto),
                  ),
                  _PickerTab.google => _SingleActionTab(
                    isBusy: _isBusy,
                    icon: Icons.account_circle_outlined,
                    idleLabel: 'Use My Google Photo',
                    busyLabel: 'Saving...',
                    onPressed: widget.onUseGooglePhoto == null
                        ? null
                        : () => _run(widget.onUseGooglePhoto!),
                  ),
                },

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _isBusy
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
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

/// Build avatar / Upload photo / Google photo segmented switcher —
/// matches the website's rounded pill tab bar.
class _TabSwitcher extends StatelessWidget {
  const _TabSwitcher({
    required this.value,
    required this.showGoogleTab,
    required this.onChanged,
  });

  final _PickerTab value;
  final bool showGoogleTab;
  final ValueChanged<_PickerTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trackColor = theme.brightness == Brightness.dark
        ? AppColors.darkSurfaceSoft
        : AppColors.surfaceSoft;

    final tabs = <_PickerTab, String>{
      _PickerTab.build: 'Build avatar',
      _PickerTab.upload: 'Upload photo',
      if (showGoogleTab) _PickerTab.google: 'Google photo',
    };

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final entry in tabs.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: value == entry.key
                        ? theme.colorScheme.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: value == entry.key
                        ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                        : null,
                  ),
                  child: Text(
                    entry.value,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: value == entry.key
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The "Build avatar" tab: a shuffle action, a scrollable list of
/// category rows (capped at 300px, same as the website's own
/// `max-h-[300px] overflow-y-auto`), and a save button.
class _BuildAvatarTab extends StatelessWidget {
  const _BuildAvatarTab({
    required this.config,
    required this.isBusy,
    required this.onShuffle,
    required this.onConfigChanged,
    required this.onSave,
  });

  final AvatarConfig config;
  final bool isBusy;
  final VoidCallback onShuffle;
  final ValueChanged<AvatarConfig> onConfigChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: isBusy ? null : onShuffle,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.teacher,
              backgroundColor: AppColors.teacher.withValues(alpha: 0.06),
              side: BorderSide(
                color: AppColors.teacher.withValues(alpha: 0.45),
              ),
            ),
            icon: const Icon(Icons.shuffle_rounded, size: 18),
            label: const Text('Shuffle everything'),
          ),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 300),
          child: SingleChildScrollView(
            child: Column(
              children: [
                _SwatchRow(
                  label: 'Skin tone',
                  swatches: kSkinTones,
                  selectedId: config.skin,
                  onPick: (v) => onConfigChanged(config.copyWith(skin: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Hair style',
                  value: config.hair,
                  options: kHairStyles,
                  hint: config.headwear == 'hijab'
                      ? 'hidden under hijab'
                      : null,
                  onChange: (v) => onConfigChanged(config.copyWith(hair: v)),
                ),
                const Divider(height: 1),
                _SwatchRow(
                  label: 'Hair / hijab color',
                  swatches: kHairColors,
                  selectedId: config.hairColor,
                  onPick: (v) =>
                      onConfigChanged(config.copyWith(hairColor: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Headwear',
                  value: config.headwear,
                  options: kHeadwearStyles,
                  onChange: (v) =>
                      onConfigChanged(config.copyWith(headwear: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Eyes',
                  value: config.eyes,
                  options: kEyeStyles,
                  onChange: (v) => onConfigChanged(config.copyWith(eyes: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Eyebrows',
                  value: config.eyebrows,
                  options: kEyebrowStyles,
                  onChange: (v) =>
                      onConfigChanged(config.copyWith(eyebrows: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Mouth',
                  value: config.mouth,
                  options: kMouthStyles,
                  onChange: (v) => onConfigChanged(config.copyWith(mouth: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Facial hair',
                  value: config.facialHair,
                  options: kFacialHairStyles,
                  onChange: (v) =>
                      onConfigChanged(config.copyWith(facialHair: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Glasses',
                  value: config.glasses,
                  options: kGlassesStyles,
                  onChange: (v) =>
                      onConfigChanged(config.copyWith(glasses: v)),
                ),
                const Divider(height: 1),
                _CycleRow(
                  label: 'Outfit style',
                  value: config.outfitShape,
                  options: kOutfitShapes,
                  onChange: (v) =>
                      onConfigChanged(config.copyWith(outfitShape: v)),
                ),
                const Divider(height: 1),
                _SwatchRow(
                  label: 'Outfit color',
                  swatches: kOutfitColors,
                  selectedId: config.outfitColor,
                  onPick: (v) =>
                      onConfigChanged(config.copyWith(outfitColor: v)),
                ),
                const Divider(height: 1),
                _BackgroundSwatchRow(
                  itemCount: kAvatarBackgrounds.length,
                  isSelected: (i) => i == config.bg,
                  onPick: (i) => onConfigChanged(config.copyWith(bg: i)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isBusy ? null : onSave,
            icon: isBusy
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : const Icon(Icons.check_rounded),
            label: Text(isBusy ? 'Saving...' : 'Save This Avatar'),
          ),
        ),
      ],
    );
  }
}

/// The "Upload photo" / "Google photo" tabs — both are just one
/// button, so they share this widget.
class _SingleActionTab extends StatelessWidget {
  const _SingleActionTab({
    required this.isBusy,
    required this.icon,
    required this.idleLabel,
    required this.busyLabel,
    required this.onPressed,
  });

  final bool isBusy;
  final IconData icon;
  final String idleLabel;
  final String busyLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: isBusy ? null : onPressed,
          icon: isBusy
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : Icon(icon),
          label: Text(isBusy ? busyLabel : idleLabel),
        ),
      ),
    );
  }
}

/// Renders whatever the teacher currently has saved — a real image
/// (network or base64 `data:` URI) or, failing that, their initials.
/// A trimmed-down version of the profile header's own avatar
/// rendering, sized for this sheet's live preview.
class _AvatarPreviewCircle extends StatelessWidget {
  const _AvatarPreviewCircle({
    required this.size,
    required this.initials,
    required this.imageUrl,
  });

  final double size;
  final String initials;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget fallback() => Text(
      initials,
      style: AppTextStyles.headingLarge.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w800,
        fontSize: size * 0.34,
      ),
    );

    Widget content;
    final url = imageUrl;

    if (url == null || url.isEmpty) {
      content = fallback();
    } else if (url.startsWith('data:')) {
      final commaIndex = url.indexOf(',');
      final bytes =
      commaIndex == -1 ? null : _tryDecodeBase64(url.substring(commaIndex + 1));
      content = bytes == null
          ? fallback()
          : Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => fallback(),
      );
    } else if (url.startsWith('http')) {
      content = Image.network(
        url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => fallback(),
      );
    } else {
      content = fallback();
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.teacher, Color(0xFF14B8A6)],
        ),
        border: Border.all(color: theme.dividerColor),
      ),
      child: ClipOval(child: content),
    );
  }
}

/// Decodes the base64 portion of a `data:` URI, returning null instead
/// of throwing if the string is malformed.
Uint8List? _tryDecodeBase64(String base64Data) {
  try {
    return base64Decode(base64Data);
  } catch (_) {
    return null;
  }
}

/// A style category with prev/next arrows and the current option's
/// name in between — matches the website's CycleRow, including its
/// optional hint line (e.g. "hidden under hijab").
class _CycleRow extends StatelessWidget {
  const _CycleRow({
    required this.label,
    required this.value,
    required this.options,
    required this.onChange,
    this.hint,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChange;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final index = options.indexOf(value);

    void go(int direction) {
      final nextIndex =
          (index + direction + options.length) % options.length;
      onChange(options[nextIndex]);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          _ArrowButton(
            icon: Icons.chevron_left_rounded,
            onTap: () => go(-1),
          ),
          SizedBox(
            width: 78,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          _ArrowButton(
            icon: Icons.chevron_right_rounded,
            onTap: () => go(1),
          ),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: theme.dividerColor),
        ),
        child: Icon(
          icon,
          size: 17,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A color category rendered as swatch circles — matches the
/// website's SwatchRow.
class _SwatchRow extends StatelessWidget {
  const _SwatchRow({
    required this.label,
    required this.swatches,
    required this.selectedId,
    required this.onPick,
  });

  final String label;
  final List<AvatarSwatch> swatches;
  final String selectedId;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final swatch in swatches)
                InkWell(
                  onTap: () => onPick(swatch.id),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: swatch.color,
                      border: swatch.id == selectedId
                          ? Border.all(
                        color: AppColors.teacher,
                        width: 2.4,
                      )
                          : Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Same as [_SwatchRow] but for the background gradients, which are
/// indexed rather than id-keyed — matches the website's BackgroundRow.
class _BackgroundSwatchRow extends StatelessWidget {
  const _BackgroundSwatchRow({
    required this.itemCount,
    required this.isSelected,
    required this.onPick,
  });

  final int itemCount;
  final bool Function(int index) isSelected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Background',
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var index = 0; index < itemCount; index++)
                InkWell(
                  onTap: () => onPick(index),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: kAvatarBackgrounds[index],
                      ),
                      border: isSelected(index)
                          ? Border.all(
                        color: AppColors.teacher,
                        width: 2.4,
                      )
                          : Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
