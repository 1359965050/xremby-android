import 'package:mockito/annotations.dart';
import 'package:xremby/data/repositories/emby_repository.dart';
import 'package:xremby/data/services/audio/audio_service.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/features/player/core/player_persist.dart';
import 'package:xremby/features/player/core/subtitle_style.dart';
import 'package:xremby/features/player/core/video_engine.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/shared/utils/logger.dart';

// 生成 Mock 类
// 运行命令: dart run build_runner build
@GenerateMocks([
  VideoEngine,
  EmbyRepository,
  MediaHelper,
  AppAudioService,
  PlayerPersist,
  LogService,
  SubtitleStyleService,
  SettingsCubit,
])
void main() {
  // 生成的 Mock 类：
  // - MockVideoEngine
  // - MockEmbyRepository
  // - MockMediaHelper
  // - MockAppAudioService
  // - MockPlayerPersist
  // - MockLogService
  // - MockSubtitleStyleService
  // - MockSettingsCubit
}
