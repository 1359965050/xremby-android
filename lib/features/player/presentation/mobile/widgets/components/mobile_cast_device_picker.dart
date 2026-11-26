import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/cast/cast_controller.dart';
import 'package:xremby/features/player/logic/player_controller.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class MobileCastDevicePicker extends StatefulWidget {
  const MobileCastDevicePicker({super.key, this.onDeviceSelected});

  final void Function(CastDevice device)? onDeviceSelected;

  static Future<void> show(
    BuildContext context, {
    void Function(CastDevice device)? onDeviceSelected,
  }) async {
    final castController = context.read<CastController>();
    final playerController = onDeviceSelected == null ? context.read<PlayerController>() : null;

    return showDialog(
      context: context,
      builder: (dialogContext) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: castController),
          if (playerController != null)
            ChangeNotifierProvider.value(value: playerController),
        ],
        child: MobileCastDevicePicker(onDeviceSelected: onDeviceSelected),
      ),
    );
  }

  @override
  State<MobileCastDevicePicker> createState() => _MobileCastDevicePickerState();
}

class _MobileCastDevicePickerState extends State<MobileCastDevicePicker> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CastController>().startSearch();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final castController = context.watch<CastController>();

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 320,
          height: 400,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            boxShadow: [
              BoxShadow(
                color: theme.primary.withValues(alpha: 0.25),
                blurRadius: 25,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              // 头部
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.cast_rounded, color: theme.primary, size: 22),
                    const SizedBox(width: 12),
                    const Text(
                      '选择投屏设备',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (castController.isSearching)
                      const CupertinoActivityIndicator(color: Colors.white)
                    else
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.white70),
                        onPressed: castController.startSearch,
                      ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 1),

              // 设备列表
              Expanded(
                child: castController.devices.isEmpty
                    ? _buildEmptyState(castController.isSearching)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: castController.devices.length,
                        itemBuilder: (context, index) {
                          final device = castController.devices[index];
                          final isConnected =
                              castController.selectedDevice?.id ==
                              device.id;

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 4,
                            ),
                            leading: Icon(
                              _getProtocolIcon(device.protocol),
                              color: isConnected ? theme.primary : Colors.white70,
                            ),
                            title: Text(
                              device.name,
                              style: TextStyle(
                                color: isConnected ? theme.primary : Colors.white,
                                fontSize: 14,
                                fontWeight: isConnected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              device.description,
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 12,
                              ),
                            ),
                            trailing: isConnected
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: theme.primary,
                                    size: 20,
                                  )
                                : null,
                            onTap: () async {
                              final pController = context.read<PlayerController>();
                              await castController.connectToDevice(device);
                              
                              if (!mounted) return;
                              
                              if (widget.onDeviceSelected != null) {
                                widget.onDeviceSelected!(device);
                              } else {
                                pController.castCurrentMedia();
                              }
                              
                              if (context.mounted) {
                                Navigator.pop(context);
                              }
                            },
                          );
                        },
                      ),
              ),

              // 底部状态
              if (castController.isConnected)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.link_rounded,
                        color: Colors.green,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '已连接到: ${castController.selectedDevice?.name}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: castController.disconnect,
                        child: const Text(
                          '断开',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getProtocolIcon(CastProtocolType type) {
    switch (type) {
      case CastProtocolType.dlna:
        return Icons.tv_rounded;
      case CastProtocolType.airplay:
        return Icons.airplay_rounded;
      case CastProtocolType.chromecast:
        return Icons.cast_connected_rounded;
    }
  }

  Widget _buildEmptyState(bool isSearching) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, color: Colors.white24, size: 64),
            const SizedBox(height: 16),
            Text(
              isSearching ? '正在寻找可用设备...' : '未发现可用设备',
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
            if (!isSearching) ...[
              const SizedBox(height: 24),
              const Text(
                '请确保您的手机和电视在同一 Wi-Fi 网络下',
                style: TextStyle(color: Colors.white24, fontSize: 12),
              ),
            ],
          ],
        ),
      );
}
