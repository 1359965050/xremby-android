import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/update_service.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    required this.updateInfo,
    super.key,
    this.onInstallApk,
  });

  final UpdateInfo updateInfo;
  final Future<void> Function(String filePath)? onInstallApk;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  double _progress = 0;
  bool _isDownloading = false;
  String? _error;
  bool _isCompleted = false;
  CancelToken? _cancelToken;
  UpdateMirror? _activeMirror;
  int _mirrorAttempt = 0;
  int _mirrorTotal = 0;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    final l10n = AppLocalizations.of(context)!;
    final updateService = locator<UpdateService>();
    final preferredName = updateService.mirrorDisplayName(
      updateService.preferredMirrorId,
      l10n,
    );

    return AlertDialog(
      backgroundColor: theme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                _isCompleted ? Icons.check_circle : Icons.rocket_launch,
                color: theme.primary,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.updateFound(widget.updateInfo.latestVersion),
              style: theme.titleStyle.copyWith(fontSize: 18),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.currentVersion(widget.updateInfo.currentVersion),
              style: TextStyle(
                color: theme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
            if (widget.updateInfo.resolvedMirrorId != null) ...[
              const SizedBox(height: 4),
              Text(
                l10n.updateCheckSourceLabel(
                  updateService.mirrorDisplayName(
                    widget.updateInfo.resolvedMirrorId!,
                    l10n,
                  ),
                ),
                style: TextStyle(
                  color: theme.onSurfaceVariant.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (!_isDownloading && !_isCompleted) ...[
              InkWell(
                onTap: () => _showMirrorPicker(context, l10n),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: theme.onSurface.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.cloud_download,
                        size: 16,
                        color: theme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.updateMirrorSettingTitle,
                          style: TextStyle(
                            color: theme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        preferredName,
                        style: TextStyle(
                          color: theme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: 14,
                        color: theme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Divider(color: theme.onSurface.withValues(alpha: 0.1)),
              if (widget.updateInfo.releaseNotes != null &&
                  widget.updateInfo.releaseNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  widget.updateInfo.releaseNotes!,
                  style: TextStyle(
                    color: theme.onSurface.withValues(alpha: 0.8),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ],
            if (_isDownloading) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: theme.primary.withValues(alpha: 0.1),
                  color: theme.primary,
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  l10n.downloadingProgress((_progress * 100).toStringAsFixed(1)),
                  style: TextStyle(
                    color: theme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (_activeMirror != null && _mirrorTotal > 0) ...[
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    l10n.updateMirrorDownloading(
                      updateService.mirrorDisplayName(_activeMirror!.id, l10n),
                      _mirrorAttempt,
                      _mirrorTotal,
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.onSurfaceVariant.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: theme.error, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(color: theme.error, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_isCompleted) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Icon(Icons.check_circle_outline, color: theme.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.downloadCompleted,
                      style: TextStyle(
                        color: theme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: _buildActions(theme, l10n),
    );
  }

  List<Widget> _buildActions(AppTheme theme, AppLocalizations l10n) {
    if (_isCompleted) {
      return [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.confirm),
        ),
      ];
    }

    if (_isDownloading) {
      return [
        TextButton(
          onPressed: () {
            _cancelToken?.cancel();
          },
          child: Text(l10n.updateCancelDownload),
        ),
      ];
    }

    return [
      if (_error != null)
        TextButton(
          onPressed: _openReleasePage,
          child: Text(l10n.updateOpenReleasePage),
        )
      else
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.later),
        ),
      FilledButton(
        onPressed: _startDownload,
        style: FilledButton.styleFrom(
          backgroundColor: theme.primary,
          foregroundColor: theme.onPrimary,
        ),
        child: Text(_error != null ? l10n.retry : l10n.updateNow),
      ),
    ];
  }

  Future<void> _showMirrorPicker(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final changed = await locator<UpdateService>().showMirrorPicker(context);
    if (changed && mounted) setState(() {});
  }

  Future<void> _openReleasePage() async {
    final uri = Uri.parse(UpdateService.releasesLatestPageUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _startDownload() {
    _cancelToken?.cancel();
    final cancelToken = CancelToken();

    setState(() {
      _cancelToken = cancelToken;
      _isDownloading = true;
      _progress = 0;
      _error = null;
      _activeMirror = null;
      _mirrorAttempt = 0;
      _mirrorTotal = 0;
    });

    final l10n = AppLocalizations.of(context)!;
    final ext = widget.updateInfo.isApk ? 'apk' : 'exe';
    final fileName = 'xremby-${widget.updateInfo.latestVersion}.$ext';

    unawaited(
      locator<UpdateService>().downloadUpdate(
        url: widget.updateInfo.downloadUrl ?? '',
        fileName: fileName,
        l10n: l10n,
        cancelToken: cancelToken,
        onMirrorAttempt: (mirror, attempt, total) {
          if (mounted) {
            setState(() {
              _activeMirror = mirror;
              _mirrorAttempt = attempt;
              _mirrorTotal = total;
              _progress = 0;
            });
          }
        },
        onProgress: (progress) {
          if (mounted) {
            setState(() => _progress = progress);
          }
        },
        onCompleted: (filePath) {
          if (mounted) {
            setState(() {
              _isDownloading = false;
              _isCompleted = true;
              _cancelToken = null;
            });
            if (widget.onInstallApk != null) {
              unawaited(widget.onInstallApk!(filePath));
            } else {
              unawaited(_installApk(filePath));
            }
          }
        },
        onCancelled: () {
          if (mounted) {
            setState(() {
              _isDownloading = false;
              _cancelToken = null;
              _error = l10n.downloadCanceled;
            });
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() {
              _isDownloading = false;
              _cancelToken = null;
              _error = error;
            });
          }
        },
      ),
    );
  }

  Future<void> _installApk(String filePath) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      debugPrint('🚀 [UpdateDialog] 正在启动安装: $filePath');
      final result = await OpenFilex.open(filePath);
      debugPrint('✅ [UpdateDialog] 安装启动结果: ${result.type}');

      if (mounted) {
        if (result.type == ResultType.done) {
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted) Navigator.of(context).pop();
          });
        } else {
          setState(() {
            _error =
                '${l10n.installFailed(result.message)}\n${l10n.installManualTip}';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = l10n.installFailed(e.toString()));
      }
    }
  }
}
