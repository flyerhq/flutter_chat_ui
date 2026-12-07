import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const a = TextMessage(id: 'a', authorId: 'buyer', text: 'Invoice');
const b = TextMessage(id: 'b', authorId: 'buyer', text: 'Delivery');
const r = TextMessage(
  id: 'r',
  authorId: 'me',
  text: 'Done',
  replyToMessageId: 'b',
);

InMemoryChatController messageController(List<Message> messages) {
  final controller = InMemoryChatController(messages: messages);
  addTearDown(controller.dispose);
  return controller;
}

ReplyController replyController() {
  final replies = ReplyController();
  addTearDown(replies.dispose);
  return replies;
}

Widget chat(
  InMemoryChatController controller,
  ReplyController? replies, {
  void Function(String)? send,
  bool custom = false,
  ChatTheme? theme,
  String? author = 'Buyer',
  ScrollController? scroll,
  bool reversed = false,
}) => MaterialApp(
  home: Scaffold(
    body: Chat(
      currentUserId: 'me',
      theme: theme,
      resolveUser: (id) async =>
          author == null ? null : User(id: id, name: author),
      chatController: controller,
      replyController: replies,
      onMessageSend: send,
      onMessageLongPress:
          (context, message, {required details, required index}) async {
            final action = await showMenu<String>(
              context: context,
              position: const RelativeRect.fromLTRB(20, 20, 20, 20),
              items: [
                for (final label in ['Copy', 'Reply', 'Delete'])
                  PopupMenuItem(value: label, child: Text(label)),
              ],
            );
            if (action == 'Reply') replies!.start(message.id);
          },
      builders: Builders(
        imageMessageBuilder:
            (_, m, index, {required isSentByMe, groupStatus}) => Text(m.source),
        chatAnimatedListBuilder: scroll == null
            ? null
            : (_, itemBuilder) => ChatAnimatedList(
                itemBuilder: itemBuilder,
                reversed: reversed,
                scrollController: scroll,
                initialScrollToEndMode: InitialScrollToEndMode.none,
              ),
        composerBuilder: (_) =>
            const Composer(sendOnEnter: true, topWidget: Text('Toolbar')),
        textMessageBuilder: !custom
            ? null
            : (_, m, index, {required isSentByMe, groupStatus}) =>
                  SimpleTextMessage(
                    message: m,
                    index: index,
                    topWidget: m.replyToMessageId == null
                        ? null
                        : TextReplyPreview(targetId: m.replyToMessageId!),
                  ),
      ),
    ),
  ),
);

Finder get preview => find.byType(TextReplyPreview);
Finder quoted(String s) => find.descendant(of: preview, matching: find.text(s));
Finder get input => find.byType(TextField);

void main() {
  testWidgets(
    'changing conversations notifies an external listener after build',
    (t) async {
      final replies = replyController();
      Widget view(InMemoryChatController c) => ListenableBuilder(
        listenable: replies,
        builder: (_, child) => Column(
          children: [
            Text(
              replies.targetId ?? 'No target',
              textDirection: TextDirection.ltr,
            ),
            Expanded(child: child!),
          ],
        ),
        child: MaterialApp(
          home: Scaffold(
            body: Chat(
              chatController: c,
              replyController: replies,
              currentUserId: 'me',
              resolveUser: (id) async => User(id: id, name: 'Buyer'),
            ),
          ),
        ),
      );
      await t.pumpWidget(view(messageController([b])));
      replies.start('b');
      await t.pumpAndSettle();
      expect(find.text('b'), findsOneWidget);
      expect(quoted('Delivery'), findsOneWidget);
      await t.pumpWidget(
        view(messageController([b.copyWith(text: 'New chat')])),
      );
      expect(
        preview,
        findsNothing,
      ); // Before the deferred notification rebuilds listeners.
      await t.pumpAndSettle();
      expect(replies.targetId, isNull);
      expect(find.text('No target'), findsOneWidget);
      expect(preview, findsNothing);
    },
  );

  for (final change in [
    'remove',
    'soft delete',
    'clear',
    'replace with image',
  ]) {
    testWidgets('rejects $change before the operation stream delivers', (
      t,
    ) async {
      final c = messageController([b]);
      final replies = replyController()..start('b');
      final sent = <String>[];
      await t.pumpWidget(chat(c, replies, send: sent.add));
      await t.pumpAndSettle();
      await t.enterText(input, 'Draft');
      await t.pump();
      final submit = t.widget<TextField>(input).onSubmitted!;
      final click = t
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.send))
          .onPressed!;
      unawaited(switch (change) {
        'remove' => c.removeMessage(b),
        'soft delete' => c.updateMessage(
          b,
          b.copyWith(deletedAt: DateTime.utc(2026)),
        ),
        'clear' => c.setMessages([]),
        _ => c.updateMessage(
          b,
          const ImageMessage(id: 'b', authorId: 'buyer', source: 'photo'),
        ),
      });
      click();
      submit('Draft');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(sent, isEmpty);
      expect(replies.targetId, 'b');
      expect(find.text('Draft'), findsOneWidget);
      expect(quoted(replies.unavailableText), findsOneWidget);
    });
  }

  for (final entry in {
    'light': ChatTheme.light(),
    'independent dark': ChatTheme.dark(),
    'Material dark': ChatTheme.fromThemeData(ThemeData.dark()),
  }.entries) {
    testWidgets(
      'quotes use the foreground of each chat surface: ${entry.key}',
      (t) async {
        final theme = entry.value;
        final name = 'Long author ' * 16;
        final replies = replyController();
        final c = messageController([
          b,
          r,
          r.copyWith(id: 'received', authorId: 'buyer'),
          r.copyWith(id: 'emoji', metadata: {'isOnlyEmoji': true}),
        ]);
        await t.pumpWidget(chat(c, replies, theme: theme, author: name));
        await t.pumpAndSettle();
        replies.start('b');
        await t.pumpAndSettle();
        final quotes = t.elementList(preview).toList();
        expect(quotes, hasLength(4));
        for (final element in quotes) {
          final bubble = element
              .findAncestorWidgetOfExactType<SimpleTextMessage>();
          final onPrimary = bubble?.message.id == 'r';
          final fg = onPrimary
              ? theme.colors.onPrimary
              : theme.colors.onSurface;
          final scope = find.byElementPredicate((e) => identical(e, element));
          Text rendered(String s) => t.widget<Text>(
            find.descendant(of: scope, matching: find.text(s)),
          );
          expect(rendered('Delivery').style?.color, fg);
          expect(rendered(name).style?.color, fg);
          expect(rendered(name).maxLines, 1);
          final box = t.widget<Container>(
            find.descendant(of: scope, matching: find.byType(Container)).first,
          );
          final border =
              (box.decoration as BoxDecoration).border as BorderDirectional;
          expect(border.start.color, onPrimary ? fg : theme.colors.primary);
        }
        expect(
          t
              .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close))
              .color,
          theme.colors.onSurface,
        );
      },
    );
  }

  testWidgets(
    'unresolved author occupies no row; status changes do not rebuild a quote',
    (t) async {
      final c = messageController([b, r]);
      final replies = replyController();
      await t.pumpWidget(chat(c, replies, author: null));
      await t.pumpAndSettle();
      expect(quoted(''), findsNothing);
      final before = t.widget<Text>(quoted('Delivery'));
      await c.updateMessage(b, b.copyWith(seenAt: DateTime.utc(2026)));
      await t.pumpAndSettle();
      expect(identical(t.widget<Text>(quoted('Delivery')), before), isTrue);
      replies.start('b');
      await t.pumpAndSettle();
      replies.cancel();
      await t.pumpAndSettle();
      final field = t.widget<TextField>(input);
      await c.removeMessage(b);
      await t.pumpAndSettle();
      expect(identical(t.widget<TextField>(input), field), isTrue);
    },
  );

  for (final mode in ['no opt-in', 'reading history', 'reversed']) {
    testWidgets('composer growth respects scroll position: $mode', (t) async {
      final count = mode == 'no opt-in' ? 13 : 32;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final c = messageController([
        for (var i = 0; i < count; i++) b.copyWith(id: 'm$i', text: 'Item $i'),
      ]);
      final replies = mode == 'no opt-in' ? null : replyController();
      await t.pumpWidget(
        chat(c, replies, scroll: scroll, reversed: mode == 'reversed'),
      );
      await t.pumpAndSettle();
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      expect(scroll.offset, 0);
      if (mode == 'reading history') scroll.jumpTo(100);
      replies?.start('m0');
      await t.pumpAndSettle();
      expect(scroll.offset, mode == 'reading history' ? 100 : 0);
      if (mode == 'reversed') {
        expect(
          t
              .getBottomLeft(
                find.widgetWithText(SimpleTextMessage, 'Item ${count - 1}'),
              )
              .dy,
          lessThanOrEqualTo(t.getTopLeft(find.text('Toolbar')).dy),
        );
      }
    });
  }

  for (final keyboard in [false, true]) {
    testWidgets('menu reply, cancel and dispatch once (keyboard: $keyboard)', (
      t,
    ) async {
      final c = messageController([
        for (var i = 0; i < 24; i++)
          TextMessage(id: 'old-$i', authorId: 'buyer', text: 'Earlier $i'),
        a,
        b,
      ]);
      final replies = replyController();
      final sent = <(String, String?)>[];
      await t.pumpWidget(
        chat(
          c,
          replies,
          custom: true,
          send: (s) {
            sent.add((s, replies.targetId));
          },
        ),
      );
      await t.pumpAndSettle();
      Future<void> select(String text) async {
        await t.longPress(find.text(text));
        await t.pumpAndSettle();
        expect(find.text('Copy'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);
        await t.tap(find.text('Reply'));
        await t.pumpAndSettle();
      }

      await select('Invoice');
      expect(quoted('Invoice'), findsOneWidget);
      await t.tap(find.byIcon(Icons.close));
      await t.pumpAndSettle();
      await select('Delivery');
      expect(quoted('Buyer'), findsOneWidget);
      expect(find.text('Toolbar'), findsOneWidget);
      final last = find.widgetWithText(SimpleTextMessage, 'Delivery');
      expect(
        t.getBottomLeft(last).dy,
        lessThanOrEqualTo(t.getTopLeft(find.text('Toolbar')).dy),
      );
      await t.tap(input);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump();
      expect(replies.targetId, 'b');
      await t.enterText(input, ' Done ');
      await t.pump();
      if (keyboard) {
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
      } else {
        await t.tap(find.byIcon(Icons.send));
      }
      await t.pumpAndSettle();
      expect(preview, findsNothing);
      await t.enterText(input, 'Next');
      await t.pump();
      await t.tap(find.byIcon(Icons.send));
      expect(sent, [('Done', 'b'), ('Next', null)]);
    });
  }

  testWidgets(
    'restored reply follows original through pagination, edit, deletion and set',
    (t) async {
      final c = messageController([Message.fromJson(r.toJson())]);
      final replies = ReplyController(unavailableText: 'Unavailable');
      addTearDown(replies.dispose);
      await t.pumpWidget(chat(c, replies));
      await t.pumpAndSettle();
      expect(quoted('Unavailable'), findsOneWidget);
      await c.insertAllMessages([b], index: 0);
      await t.pumpAndSettle();
      expect(quoted('Delivery'), findsOneWidget);
      final edited = b.copyWith(text: 'Tomorrow');
      await c.updateMessage(b, edited);
      await t.pumpAndSettle();
      expect(quoted('Tomorrow'), findsOneWidget);
      await c.updateMessage(
        edited,
        edited.copyWith(deletedAt: DateTime.utc(2026)),
      );
      await t.pumpAndSettle();
      expect(quoted('Tomorrow'), findsNothing);
      expect(quoted('Unavailable'), findsOneWidget);
      await c.setMessages([b, r]);
      await t.pumpAndSettle();
      expect(quoted('Delivery'), findsOneWidget);
      await c.removeMessage(b);
      await t.pumpAndSettle();
      expect(quoted('Unavailable'), findsOneWidget);
    },
  );

  testWidgets(
    'lost target blocks sending without losing text; cancel explicitly sends plain',
    (t) async {
      final c = messageController([b]);
      final replies = replyController();
      final sent = <String?>[];
      await t.pumpWidget(
        chat(c, replies, send: (_) => sent.add(replies.targetId)),
      );
      await t.pumpAndSettle();
      replies.start('b');
      await t.enterText(input, 'Keep me');
      await c.removeMessage(b);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.tap(find.byIcon(Icons.send));
      await t.pump();
      expect(sent, isEmpty);
      expect(find.text('Keep me'), findsOneWidget);
      expect(quoted(replies.unavailableText), findsOneWidget);
      await t.tap(find.byIcon(Icons.close));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.send));
      expect(sent, [null]);
    },
  );

  testWidgets('new conversation cannot resolve or send a previous target', (
    t,
  ) async {
    final c = messageController([b]);
    final replies = replyController();
    await t.pumpWidget(chat(c, replies));
    await t.pumpAndSettle();
    replies.start('b');
    await t.pumpAndSettle();
    await t.enterText(input, 'Draft');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(replies.targetId, 'b');
    expect(find.text('Draft'), findsOneWidget);
    await t.pumpWidget(chat(messageController([r]), replies));
    await t.pumpAndSettle();
    expect(replies.targetId, isNull);
    expect(quoted('Delivery'), findsNothing);
    expect(quoted(replies.unavailableText), findsOneWidget);
  });

  testWidgets(
    'without opt-in, ordinary send and custom bubbles remain unchanged',
    (t) async {
      final sent = <String>[];
      await t.pumpWidget(
        chat(messageController([b, r]), null, send: sent.add, custom: true),
      );
      await t.pumpAndSettle();
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      await t.enterText(input, 'Plain');
      await t.pump();
      await t.tap(find.byIcon(Icons.send));
      expect(sent, ['Plain']);
    },
  );
}
