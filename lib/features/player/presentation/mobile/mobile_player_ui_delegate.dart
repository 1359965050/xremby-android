import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:xremby/features/player/logic/player_controller.dart';

class MobilePlayerUIDelegate {
  const MobilePlayerUIDelegate({
    required this.controller,
    required this.showEpisodesList,
    required this.brightness,
    required this.selectedSeason,
    required this.showDanmuPanel,
    required this.showCastPicker,
    required this.showDanmuSearchDialog,
    required this.showDanmuSettings,
    required this.toggleEpisodesList,
    required this.onSeasonSelected,
    required this.showRateMenu,
    required this.showAudioMenu,
    required this.showSubtitleMenu,
    required this.showVersionMenu,
    required this.onBrightnessChanged,
    required this.systemVolume,
    required this.onSystemVolumeChanged,
    required this.onBack,
    required this.showSettings,
    required this.onPipPressed,
    required this.showFitMenu,
    this.brightnessListenable,
    this.systemVolumeListenable,
    this.onVisibilityChanged,
    this.fastForwardSeconds = 10,
    this.fastBackwardSeconds = 10,
    this.longPressRate = 2.0,
    this.autoHideSeconds = 5,
    this.targetServerId,
    this.initialImageId,
    this.initialImageTag,
    this.initialImageType,
    this.heroTag,
  });

  final PlayerController controller;
  final bool showEpisodesList;
  final double brightness;
  final double systemVolume;
  final ValueListenable<double>? brightnessListenable;
  final ValueListenable<double>? systemVolumeListenable;
  final int? selectedSeason;
  final int fastForwardSeconds;
  final int fastBackwardSeconds;
  final double longPressRate;
  final int autoHideSeconds;
  final String? targetServerId;
  
  // 占位背景元数据
  final String? initialImageId;
  final String? initialImageTag;
  final String? initialImageType;
  final String? heroTag;

  // Handlers
  final Future<void> Function(BuildContext context, {LayerLink? danmuBtnLink}) showDanmuPanel;
  final Future<void> Function(BuildContext) showCastPicker;
  final Future<void> Function(BuildContext, String) showDanmuSearchDialog;
  final Future<void> Function(BuildContext) showDanmuSettings;
  final Future<void> Function() toggleEpisodesList;
  final ValueChanged<int?> onSeasonSelected;
  final Future<void> Function(BuildContext) showRateMenu;
  final Future<void> Function(BuildContext) showAudioMenu;
  final Future<void> Function(BuildContext) showSubtitleMenu;
  final Future<void> Function(BuildContext) showVersionMenu;
  final ValueChanged<double> onBrightnessChanged;
  final ValueChanged<double> onSystemVolumeChanged;
  final Future<void> Function() onBack;
  final Future<void> Function() showSettings;
  final VoidCallback onPipPressed;
  final Future<void> Function(BuildContext, {LayerLink? link}) showFitMenu;
  final ValueChanged<bool>? onVisibilityChanged;
}
