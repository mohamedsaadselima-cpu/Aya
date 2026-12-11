import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// The app's one switch.
///
/// Every switch in Al-Nada is this widget: the adhan settings, the
/// notifications, the audio settings, the reader and the adhkar. It is built
/// only from palette tokens, so it re-skins itself with the palette instead of
/// carrying a colour of its own.
///
/// Two states have to read at a glance on a phone:
/// * off is a card-coloured track with a visible edge and a darker, inset
///   thumb, so it never reads as disabled;
/// * on is the action colour, with a thumb in the label-on-action tone and a
///   ring around it, so the knob is unmistakable.
class AyaSwitch extends StatelessWidget {
  const AyaSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  /// The standard Material switch size, so the hit area is the one people
  /// already know.
  static const double trackWidth = 52;
  static const double trackHeight = 32;
  static const double thumbSize = 24;
  static const double _inset = 4;

  bool get _enabled => onChanged != null;

  @override
  Widget build(BuildContext context) {
    final Color track = value ? Aya.primary : Aya.cardFill;
    final Color edge = value
        ? Aya.primary
        // A card-coloured track on a card-coloured ground has no edge of its
        // own, which is what made the old off state look disabled. The edge
        // comes from the secondary text tone, which clears 3:1 on both
        // grounds, and it is a token, not a literal.
        : Aya.textTertiary.withValues(alpha: 0.55);
    final Color thumb = value ? Aya.onPrimary : Aya.textTertiary;

    final Widget control = Semantics(
      label: semanticLabel,
      toggled: value,
      enabled: _enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _enabled ? () => onChanged!(!value) : null,
        child: SizedBox(
          width: trackWidth,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: trackWidth,
              height: trackHeight,
              padding: const EdgeInsets.all(_inset),
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(trackHeight / 2),
                border: Border.all(color: edge),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: value
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: Container(
                  width: thumbSize,
                  height: thumbSize,
                  decoration: BoxDecoration(
                    color: thumb,
                    shape: BoxShape.circle,
                    // A hairline ring keeps the knob off the track colour in
                    // both directions, and the shadow lifts it a little.
                    border: Border.all(
                      color: value
                          ? Aya.primary.withValues(alpha: 0.35)
                          : Colors.transparent,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Aya.groundDeep.withValues(alpha: 0.18),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return _enabled ? control : Opacity(opacity: 0.45, child: control);
  }
}

/// A switch with its label and an optional second line, the shape the settings
/// screens use. The whole row is the hit area.
class AyaSwitchTile extends StatelessWidget {
  const AyaSwitchTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Widget text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(title, style: Aya.sans(13, weight: 500)),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            style: Aya.sans(11, weight: 400, color: Aya.textSecondary),
          ),
        ],
      ],
    );

    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: <Widget>[
              if (leading != null) ...<Widget>[leading!, const SizedBox(width: 10)],
              Expanded(child: text),
              if (trailing != null) ...<Widget>[trailing!, const SizedBox(width: 10)],
              AyaSwitch(value: value, onChanged: onChanged, semanticLabel: title),
            ],
          ),
        ),
      ),
    );
  }
}
