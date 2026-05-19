# 拾光 LifeBits

拾光是一款生活信息整理助手，帮助用户把聊天、通知、快递、账单等零散信息整理成清晰的备忘和提醒。

## 当前版本

v0.2 local MVP

## 已实现功能

- Text input
- Mock AI extraction
- Editable confirmation
- Local SQLite storage
- Recent records
- History search
- Detail view
- Delete record

## 技术栈

- Flutter
- Dart
- SQLite / sqflite

## 本地运行方式

```bash
flutter pub get
flutter run
```

如需指定 Android emulator：

```bash
flutter run -d emulator-5554
```

## 当前限制

- No real AI API yet
- No OCR yet
- No cloud sync
- No login
- Natural language time parsing is still simple

## 后续计划

- Real LLM extraction
- Screenshot OCR
- Local notification reminders
- Calendar integration
- Cloud sync
