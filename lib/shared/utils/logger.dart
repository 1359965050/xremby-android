import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:logger/logger.dart' as pkg_logger;
import 'package:path_provider/path_provider.dart';
import 'package:xremby/core/error/error_tracker.dart';

enum LogLevel { trace, debug, info, warning, error }

class LogRecord {
  LogRecord({
    required this.level,
    required this.message,
    this.tag,
    this.error,
    this.stackTrace,
  }) : time = DateTime.now();
  final LogLevel level;
  final String message;
  final String? tag;
  final dynamic error;
  final StackTrace? stackTrace;
  final DateTime time;

  /// 格式化为可读字符串
  String format() {
    final timeStr = DateFormat('HH:mm:ss.SSS').format(time);
    final levelStr = level.name.toUpperCase().padRight(5);
    final tagStr = tag != null ? '[$tag] ' : '';
    String result = '[$timeStr] $levelStr $tagStr${LogService.sanitize(message)}';
    if (error != null) {
      result += '\n  Error: ${LogService.sanitize(error.toString())}';
    }
    if (stackTrace != null) {
      result +=
          '\n  StackTrace: ${stackTrace.toString().split('\n').take(3).join('\n  ')}';
    }
    return result;
  }
}

class LogService {
  factory LogService() => _instance;
  LogService._internal();
  // 单例模式 (配合 GetIt 使用)
  static final LogService _instance = LogService._internal();

  static final RegExp _sensitiveQueryRegex = RegExp(
    r'(api_key|token|access_token|password|pw|secret|authorization|x-emby-token|cookie|sig|signature)=([^&\s#]+)',
    caseSensitive: false,
  );
  static final RegExp _sensitiveHeaderRegex = RegExp(
    r'(Authorization|X-Emby-Token|X-Emby-Authorization|Cookie)\s*[:=]\s*([^\r\n,}\]]+)',
    caseSensitive: false,
  );
  static final RegExp _sensitiveJsonRegex = RegExp(
    r'"(AccessToken|Token|Pw|Password|Secret|api_key|apiKey)"\s*:\s*"[^"]*"',
    caseSensitive: false,
  );
  static final RegExp _urlUserInfoRegex = RegExp(
    r'(https?://)[^/@\s]+@',
    caseSensitive: false,
  );

  /// 对日志文本中的凭证、Token、密码和内嵌认证信息进行统一脱敏
  static String sanitize(String input) {
    if (input.isEmpty) return input;
    return input
        .replaceAllMapped(
          _sensitiveQueryRegex,
          (m) => '${m.group(1)}=***',
        )
        .replaceAllMapped(
          _sensitiveHeaderRegex,
          (m) => '${m.group(1)}: ***',
        )
        .replaceAllMapped(
          _sensitiveJsonRegex,
          (m) => '"${m.group(1)}":"***"',
        )
        .replaceAllMapped(
          _urlUserInfoRegex,
          (m) => '${m.group(1)}***@',
        );
  }

  /// 对 URL 脱敏，默认剥离敏感查询参数与账号信息，可选隐藏主机名
  static String redactUrl(String url, {bool maskHost = false}) {
    final sanitized = sanitize(url);
    if (!maskHost) return sanitized;
    try {
      final uri = Uri.parse(sanitized);
      if (uri.hasAuthority) {
        final masked = uri.replace(
          userInfo: '',
          host: '***',
        );
        return masked.toString();
      }
    } catch (_) {}
    return sanitized;
  }

  /// 对 Token / ID 等标识做首尾掩码，避免明文输出
  static String maskIdentifier(String? value) {
    if (value == null || value.isEmpty) return 'null';
    if (value.length <= 4) return '***';
    return '***${value.substring(value.length - 4)}';
  }

  // 错误广播流，用于 UI 层监听并弹出提示
  final StreamController<LogRecord> _errorStreamController =
      StreamController<LogRecord>.broadcast();
  Stream<LogRecord> get errorStream => _errorStreamController.stream;

  // 内存日志缓存，用于导出或查看历史 (保留最近500条)
  static const int _maxHistorySize = 500;
  final List<LogRecord> _history = [];

  pkg_logger.Logger? _logger;
  bool _loggerInitialized = false;

  File? _logFile;
  IOSink? _logSink;
  final List<String> _pendingLogs = [];
  bool _isFileLoggingInitializing = false;

  Future<void> initFileLogging() async {
    if (_isFileLoggingInitializing || _logSink != null) return;
    _isFileLoggingInitializing = true;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final logsDir = Directory('${directory.path}/logs');
      if (!logsDir.existsSync()) {
        logsDir.createSync(recursive: true);
      }
      
      _logFile = File('${logsDir.path}/console.log');
      
      // 如果文件大小超过 10MB，则在启动时清空，防止无限增长
      if (_logFile!.existsSync() && _logFile!.lengthSync() > 10 * 1024 * 1024) {
        _logFile!.writeAsStringSync('');
      }
      
      _logSink = _logFile!.openWrite(mode: FileMode.append);
      
      // 刷入暂存的起步日志
      if (_pendingLogs.isNotEmpty) {
        _pendingLogs.forEach(_logSink!.writeln);
        _pendingLogs.clear();
      }
      
      _logSink!.writeln('\n=== APP STARTED AT ${DateTime.now().toIso8601String()} ===\n');
    } catch (e) {
      developer.log('Failed to init file logging: $e', name: 'LogService');
    } finally {
      _isFileLoggingInitializing = false;
    }
  }

  void writeRawLog(String line) {
    final safeLine = sanitize(line);
    final sink = _logSink;
    if (sink != null) {
      try {
        sink.writeln(safeLine);
      } catch (e) {
        developer.log('Failed to write raw log: $e', name: 'LogService');
      }
    } else {
      _pendingLogs.add(safeLine);
      if (_pendingLogs.length > 1000) {
        _pendingLogs.removeAt(0);
      }
    }
  }

  void closeFileLogging() {
    _logSink?.close();
    _logSink = null;
  }

  void initialize() {
    if (_loggerInitialized) return;

    _logger = pkg_logger.Logger(
      printer: pkg_logger.PrettyPrinter(
        methodCount: 0, // 普通日志不显示调用栈,减少噪音
        errorMethodCount: 5, // 错误时保留少量堆栈帮助诊断
        excludeBox: {
          pkg_logger.Level.debug: true,
          pkg_logger.Level.info: true,
          pkg_logger.Level.warning: true,
        }, // 移除边框,精简输出
        noBoxingByDefault: true, // 默认无边框
      ),
      level: kDebugMode ? pkg_logger.Level.debug : pkg_logger.Level.info,
    );

    _loggerInitialized = true;
    
    // 初始化本地追加控制台日志
    initFileLogging();
  }

  void v(String message, {String? tag}) {
    _log(LogLevel.trace, message, tag: tag);
  }

  void d(String message, {String? tag}) {
    _log(LogLevel.debug, message, tag: tag);
  }

  void i(String message, {String? tag}) {
    _log(LogLevel.info, message, tag: tag);
  }

  void w(String message, {String? tag, dynamic error, StackTrace? stackTrace}) {
    _log(
      LogLevel.warning,
      message,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  void e(String message, {String? tag, dynamic error, StackTrace? stackTrace}) {
    final record = _log(
      LogLevel.error,
      message,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
    // 将错误广播给监听者 (通常是 UI)
    _errorStreamController.add(record);

    if (kReleaseMode && error != null) {
      ErrorTracker.captureException(
        error,
        stackTrace,
        tag: tag,
        extra: {'message': message},
      );
    }
  }

  LogRecord _log(
    LogLevel level,
    String message, {
    String? tag,
    dynamic error,
    StackTrace? stackTrace,
  }) {
    final safeMessage = sanitize(message);
    final safeError = error != null ? sanitize(error.toString()) : null;
    final record = LogRecord(
      level: level,
      message: safeMessage,
      tag: tag,
      error: safeError,
      stackTrace: stackTrace,
    );

    // 存储信息、警告和错误级别的日志到历史记录中
    if (level == LogLevel.info ||
        level == LogLevel.warning ||
        level == LogLevel.error) {
      if (_history.length >= _maxHistorySize) _history.removeAt(0);
      _history.add(record);
    }

    // 控制台输出
    if (kDebugMode) {
      // 使用 Logger 包进行格式化输出
      if (_loggerInitialized) {
        final taggedMessage = tag != null ? '[$tag] $message' : message;
        switch (level) {
          case LogLevel.warning:
            _logger!.w(taggedMessage, error: error, stackTrace: stackTrace);
            break;
          case LogLevel.error:
            _logger!.e(taggedMessage, error: error, stackTrace: stackTrace);
            break;
          case LogLevel.trace:
          case LogLevel.debug:
          case LogLevel.info:
            break;
        }
      } else {
        // 回退到 developer.log（如果 Logger 未初始化）
        final label = level.name.toUpperCase().padRight(5);
        final tagStr = tag != null ? '[$tag] ' : '';
        final timeStr =
            '${record.time.hour}:${record.time.minute}:${record.time.second}';

        String logMsg = '$label $timeStr $tagStr$message';
        if (error != null) logMsg += '\nError: $error';

        developer.log(
          logMsg,
          name: 'EmbyPro',
          error: error,
          stackTrace: stackTrace,
          level: _getLevelValue(level),
        );
      }
    }

    return record;
  }

  int _getLevelValue(LogLevel level) {
    switch (level) {
      case LogLevel.warning:
        return 900;
      case LogLevel.error:
        return 1000;
      case LogLevel.trace:
      case LogLevel.debug:
      case LogLevel.info:
        return 0;
    }
  }

  // ========== 新增方法：日志查看和导出 ==========

  /// 获取日志历史记录
  ///
  /// [level] 可选，按级别过滤
  /// [limit] 可选，限制返回数量（默认全部）
  List<LogRecord> getHistory({LogLevel? level, int? limit}) {
    var result = level != null
        ? _history.where((r) => r.level == level).toList()
        : List<LogRecord>.from(_history);

    if (limit != null && result.length > limit) {
      result = result.sublist(result.length - limit);
    }

    return result;
  }

  /// 获取日志数量
  int get historyCount => _history.length;

  /// 清空日志历史
  void clear() {
    _history.clear();
    i('日志已清空', tag: 'LogService');
  }

  /// 导出日志为字符串
  ///
  /// [level] 可选，按级别过滤
  /// [limit] 可选，限制导出数量
  String exportToString({LogLevel? level, int? limit}) {
    final logs = getHistory(level: level, limit: limit);
    final buffer = StringBuffer();

    buffer.writeln('=== xremby 日志导出 ===');
    buffer.writeln(
      '导出时间: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now())}',
    );
    buffer.writeln('日志条数: ${logs.length}');
    buffer.writeln('${'=' * 40}\n');

    for (final log in logs) {
      buffer.writeln(log.format());
    }

    return buffer.toString();
  }

  /// 导出日志到文件
  ///
  /// 返回导出的文件路径
  Future<String> exportToFile({LogLevel? level, int? limit}) async {
    final content = exportToString(level: level, limit: limit);

    // 获取临时目录
    final directory = await getApplicationDocumentsDirectory();
    final logsDir = Directory('${directory.path}/logs');
    if (!logsDir.existsSync()) {
      logsDir.createSync(recursive: true);
    }

    // 生成文件名
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'emby_log_$timestamp.txt';
    final filePath = '${logsDir.path}/$fileName';

    // 写入文件
    final file = File(filePath);
    await file.writeAsString(content);

    i('日志已导出: $filePath', tag: 'LogService');

    return filePath;
  }

  /// 导出控制台日志文件到系统选择的外部路径
  ///
  /// 如果成功，返回导出的目标路径；若无日志，返回 'no_data'；若用户取消或失败，返回 null
  Future<String?> exportConsoleLog() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final consoleLogFile = File('${directory.path}/logs/console.log');
      
      if (!consoleLogFile.existsSync() || consoleLogFile.lengthSync() == 0) {
        return 'no_data';
      }
      
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'xremby_console_log_$timestamp.txt';
      
      final bytes = await consoleLogFile.readAsBytes();
      final sanitizedContent = sanitize(utf8.decode(bytes, allowMalformed: true));
      final sanitizedBytes = Uint8List.fromList(utf8.encode(sanitizedContent));
      final outputPath = await FilePicker.platform.saveFile(
        dialogTitle: '选择导出日志路径',
        fileName: fileName,
        bytes: sanitizedBytes,
      );
      
      if (outputPath != null) {
        i('控制台日志已成功导出: $outputPath', tag: 'LogService');
        return outputPath;
      }
    } catch (err, stack) {
      e('导出日志失败', error: err, stackTrace: stack, tag: 'LogService');
    }
    return null;
  }

  /// 获取错误日志数量
  int get errorCount => _history.where((r) => r.level == LogLevel.error).length;

  /// 获取警告日志数量
  int get warningCount =>
      _history.where((r) => r.level == LogLevel.warning).length;

  void dispose() {
    // 作为全局单例，通常不关闭此流以支持测试环境下的连续运行
    // _errorStreamController.close();
  }

  /// 仅用于测试：清空历史记录
  @visibleForTesting
  static void reset() {
    _instance._history.clear();
  }
}
