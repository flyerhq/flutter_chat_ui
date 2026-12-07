import 'package:dio/dio.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flyer_chat/local.dart';
import 'package:flyer_chat_text_message/flyer_chat_text_message.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Local menu replies through the existing toolbar and rich bubble',
    (t) async {
      final dio = Dio();
      addTearDown(dio.close);
      await t.pumpWidget(MaterialApp(home: Local(dio: dio)));
      final chat = t.widget<Chat>(find.byType(Chat));
      final c = chat.chatController;
      const original = TextMessage(
        id: 'a',
        authorId: 'buyer',
        text: 'Delivery',
      );
      await c.insertMessage(original);
      await t.pumpAndSettle();
      await t.longPress(find.byType(FlyerChatTextMessage));
      await t.pumpAndSettle();
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      await t.tap(find.text('Reply'));
      await t.pumpAndSettle();
      expect(find.text('Clear all'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Tomorrow');
      await t.pump();
      await t.tap(find.byIcon(Icons.send));
      await t.pumpAndSettle();
      final saved = c.messages.whereType<TextMessage>().singleWhere(
        (m) => m.text == 'Tomorrow',
      );
      expect(saved.replyToMessageId, original.id);
      expect(
        find.descendant(
          of: find.byType(FlyerChatTextMessage),
          matching: find.text('Delivery'),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: find.byType(TextReplyPreview),
          matching: find.text('Delivery'),
        ),
        findsOneWidget,
      );
    },
  );
}
