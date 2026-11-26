import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/app/xremby_app.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';

class AppStartupLoader extends StatefulWidget {
  const AppStartupLoader({super.key});

  @override
  State<AppStartupLoader> createState() => _AppStartupLoaderState();
}

class _AppStartupLoaderState extends State<AppStartupLoader> {
  Future<bool>? _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initAll();
  }

  bool _isInitializing = false;

  Future<bool> _initAll() async {
    if (_isInitializing) return _initFuture ?? Future.value(false);
    _isInitializing = true;
    
    final bool isLoggedIn = await initCoreServices();
    initBackgroundServices(); // Async, no await
    
    if (isLoggedIn) {
      locator.embyRepository.warmUpConnection();
      locator.embyRepository.getUserViews().catchError((Object e) => <EmbyItem>[]);
      locator.embyRepository.getResumeItems().catchError((Object e) => <EmbyItem>[]);
    }
    return isLoggedIn;
  }

  @override
  Widget build(BuildContext context) => XrembyApp(initFuture: _initFuture);
}
