# [Flyer Chat](https://flyer.chat) 💬

[![Ship faster with a go-to chat SDK for Flutter](../../banner.png)](https://flyer.chat/docs/flutter/introduction/)

[![Pub Version](https://img.shields.io/pub/v/flutter_chat_ui?logo=flutter&color=orange)](https://pub.dev/packages/flutter_chat_ui) [![Pub Likes](https://img.shields.io/pub/likes/flutter_chat_ui?logo=flutter&color=orange&label=pub%20likes)](https://pub.dev/packages/flutter_chat_ui) [![Stars](https://img.shields.io/github/stars/flyerhq/flutter_chat_ui?style=flat&color=orange&logo=github)](https://github.com/flyerhq/flutter_chat_ui/stargazers) [![melos](https://img.shields.io/badge/maintained%20with-melos-ffffff.svg?color=orange)](https://github.com/invertase/melos)

Flyer Chat is an open-source chat UI package for Flutter applications, designed for performance, customization, and ease of integration.

## ✨ Features

- 🔄 **Backend-agnostic**: Connect to any backend service.
- 🧬 **Adaptable**: Perfect for real-time messengers, generative AI agents and LLM-based assistants, support platforms, and beyond.
- 🎨 **Highly Customizable**: Tailor the UI with extensive theme options and builder functions.
- 🧩 **Modular**: Pick and choose the features you want. You can change any part of the UI or swap it with your own custom implementation.
- ⚡ **Performance Optimized**: Built for speed and smooth animations.
- 🌐 **Cross-Platform**: Supports iOS, Android, Web, macOS, Windows, and Linux.
- 📜 **Open Source**: Free to use under the Apache 2.0 License.

## 🚀 Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_chat_core: ^2.0.0
  flutter_chat_ui: ^2.0.0
```

Then, import and use the `Chat` widget.

### Text replies

Own a `ReplyController` per conversation and pass it to `Chat(replyController: replies, ...)`. In your menu's Reply action, call `replies.start(message.id)` for a text message. In `onMessageSend`, read `replies.targetId` **before awaiting** and save it as the new message's `replyToMessageId`. Dispose the controller with the conversation.

The composer keeps your toolbar and gestures. If the target disappears, the user can cancel the quote without losing their text. Pass a controller without a send callback for display only. The default text bubble shows the currently loaded original; custom bubbles can include `TextReplyPreview(targetId: id)`. No snapshot is stored or fetched. Set `ReplyController(unavailableText: ...)` to localize the fallback. See the Local example for a complete menu and custom bubble.

For a custom bubble with a primary-colored background, pass `onPrimary: true` to the preview; leave it false for a transparent or received bubble. A fully custom composer owns its selection, submission checks and draft cleanup. The built-in composer checks the current local message list at dispatch; authorization and server-side changes are still the application's responsibility.

## 📚 Documentation & Examples

For detailed usage, customization options, different message types, controllers, and more complex scenarios, please refer to the **full documentation**:

➡️ **[flyer.chat/docs/flutter/introduction](https://flyer.chat/docs/flutter/introduction)** ⬅️

Explore the comprehensive [example application](https://github.com/flyerhq/flutter_chat_ui/tree/main/examples/flyer_chat) to see various features and customizations in action.

## 🤝 Contributing

Contributions are welcome! Please see the [CONTRIBUTING.md](https://github.com/flyerhq/flutter_chat_ui/blob/main/CONTRIBUTING.md) file in the main repository for guidelines.

## 📜 License

Licensed under the Apache License, Version 2.0. See the [LICENSE](https://github.com/flyerhq/flutter_chat_ui/blob/main/packages/flutter_chat_ui/LICENSE) file for details.
