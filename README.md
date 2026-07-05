# 拾光 LifeBits

拾光是一款生活信息整理助手，帮助用户把聊天、通知、快递、账单等零散信息整理成清晰的备忘和提醒。

## 当前版本

v0.5 local multimedia memo MVP

## 已实现功能

- Text input
- Mock AI extraction
- Editable confirmation
- Local SQLite storage
- Recent records
- History search
- Detail view
- Delete record
- 本地通知提醒
- 手动设置日期和时间
- 删除记录时取消对应提醒
- 编辑已有记录
- 标签、置顶、归档、完成状态
- 图片和语音附件
- 提醒筛选与标签筛选

## 技术栈

- Flutter
- Dart
- SQLite / sqflite
- flutter_local_notifications
- timezone
- image_picker
- record
- audioplayers
- path_provider

## 本地运行方式

```bash
flutter pub get
flutter run
```

如需指定 Android emulator：

```bash
flutter run -d emulator-5554
```

如果模拟器一直停在 Flutter 启动画面，优先冷启动模拟器：

```bash
emulator -avd Medium_Phone -no-snapshot-load
```

当前 Android Manifest 暂时关闭 Impeller，用于规避本机模拟器兼容问题。

## 当前限制

- No real AI API yet
- Media is saved locally before OCR/AI recognition
- No cloud sync
- No login
- Natural language time parsing is still simple

## 后续计划

- Real LLM extraction
- Screenshot OCR
- Backup export/import
- Calendar integration
- Cloud sync
