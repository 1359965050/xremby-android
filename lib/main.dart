import 'dart:async';

import 'package:flutter/material.dart';

import 'package:xremby/core/app/app_startup_loader.dart';
import 'package:xremby/core/init/app_initializer.dart';
import 'package:xremby/shared/utils/logger.dart';

void main() {
  // [注意] 所有的初始化都必须在 runZonedGuarded 内部进行，以确保 Zone 一致性，防止 Zone mismatch
  runZonedGuarded(
    () async {
      final bool shouldRun = await AppInitializer.preRun();
      if (shouldRun) {
        runApp(const AppStartupLoader());
      } else {
        LogService().i('已拦截重复启动请求', tag: 'Main');
      }
    },
    AppInitializer.handleGlobalError,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) {
        // 照常在 IDE/系统终端控制台打印
        parent.print(zone, line);
        // 实时写入本地 console.log 日志文件
        LogService().writeRawLog(line);
      },
    ),
  );
}
