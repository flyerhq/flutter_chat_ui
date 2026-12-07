import 'dart:async';

import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'username.dart';

/// The currently selected reply target. Own and dispose one per conversation.
/// Read [targetId] synchronously inside onMessageSend, before awaiting a save.
class ReplyController extends ChangeNotifier {
  /// Text shown when an original is not loaded, deleted, or not a text message.
  final String unavailableText;

  /// Creates an empty reply draft.
  ReplyController({this.unavailableText = 'Original message unavailable'});

  MessageID? _targetId;

  /// The selected message ID, or null for an ordinary send.
  MessageID? get targetId => _targetId;

  /// Selects a text message from an application-defined gesture or menu.
  void start(MessageID id) {
    if (_targetId == id) return;
    _targetId = id;
    notifyListeners();
  }

  /// Clears the selection without changing the composer's input text.
  void cancel() => _clear(afterFrame: false);

  void _clear({required bool afterFrame}) {
    if (_targetId == null) return;
    _targetId = null;
    if (afterFrame) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (hasListeners && _targetId == null) notifyListeners();
      });
    } else {
      notifyListeners();
    }
  }
}

/// Chat clears the old selection during build, before rendering the new list.
/// Notify external listeners only after that frame. Not part of the public API.
void clearReplyOnConversationChange(ReplyController controller) =>
    controller._clear(afterFrame: true);

/// Conversation-local lookup shared by the composer and visible previews.
class ReplyIndex extends ChangeNotifier {
  final _messages = <MessageID, TextMessage>{};
  late final StreamSubscription<ChatOperation> _subscription;

  ReplyIndex(ChatController controller) {
    _replace(controller.messages);
    _subscription = controller.operationsStream.listen(_apply);
  }

  TextMessage? operator [](MessageID id) => _messages[id];

  void _replace(List<Message> messages) {
    _messages.clear();
    for (final m in messages.whereType<TextMessage>()) {
      if (m.deletedAt == null) _messages[m.id] = m;
    }
  }

  void _apply(ChatOperation op) {
    var changed = false;
    void put(Message m) {
      if (m is TextMessage && m.deletedAt == null) {
        _messages[m.id] = m;
        changed = true;
      }
    }

    switch (op.type) {
      case ChatOperationType.set:
        _replace(op.messages!);
        changed = true;
      case ChatOperationType.insertAll:
        op.messages!.forEach(put);
      case ChatOperationType.insert:
        put(op.message!);
      case ChatOperationType.update:
        changed = _messages.remove(op.oldMessage!.id) != null;
        put(op.message!);
      case ChatOperationType.remove:
        changed = _messages.remove(op.message!.id) != null;
    }
    if (changed) notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// A one-line live quotation for a custom message bubble in a reply-enabled chat.
/// Looks up only loaded messages. It never fetches or persists a copy.
class TextReplyPreview extends StatelessWidget {
  /// ID stored in the reply's replyToMessageId.
  final MessageID targetId;

  /// Whether the surrounding bubble uses the chat theme's primary background.
  final bool onPrimary;

  /// Creates a preview for [targetId].
  const TextReplyPreview({
    super.key,
    required this.targetId,
    this.onPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final unavailableText = context.select(
      (ReplyController? r) => r?.unavailableText,
    );
    if (unavailableText == null) return const SizedBox.shrink();
    final target = context.select((ReplyIndex? index) {
      final m = index?[targetId];
      return m == null ? null : (authorId: m.authorId, text: m.text);
    });
    final theme = context.watch<ChatTheme>();
    final foreground = onPrimary
        ? theme.colors.onPrimary
        : theme.colors.onSurface;
    final color = onPrimary ? foreground : theme.colors.primary;
    return Container(
      decoration: BoxDecoration(
        border: BorderDirectional(start: BorderSide(color: color, width: 3)),
      ),
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (target != null)
            Username(
              key: ValueKey(target.authorId),
              userId: target.authorId,
              compact: true,
              style: theme.typography.labelMedium.copyWith(color: foreground),
            ),
          Text(
            target?.text ?? unavailableText,
            style: theme.typography.bodySmall.copyWith(color: foreground),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
