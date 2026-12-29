import 'package:flutter/services.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  for (final sendOnEnter in [true, false]) {
    final shortcut = sendOnEnter ? 'Enter' : 'Shift+Enter';
    testWidgets('$shortcut sends only after IME composition ends', (
      tester,
    ) async {
      final sent = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiProvider(
              providers: [
                Provider<ChatTheme>.value(value: ChatTheme.light()),
                ChangeNotifierProvider(create: (_) => ComposerHeightNotifier()),
                Provider<OnMessageSendCallback>.value(value: sent.add),
              ],
              child: Stack(
                children: [
                  Composer(
                    textEditingController: controller,
                    sendOnEnter: sendOnEnter,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.showKeyboard(find.byType(EditableText));

      Future<void> pressShortcut() async {
        if (!sendOnEnter) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        if (!sendOnEnter) {
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.pump();
      }

      const marked = TextEditingValue(
        text: '你好',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      tester.testTextInput.updateEditingValue(marked);
      await tester.pump();
      await pressShortcut();
      expect(sent, isEmpty);
      expect(controller.value, marked);

      tester.testTextInput.updateEditingValue(
        marked.copyWith(composing: TextRange.empty),
      );
      await tester.pump();
      await pressShortcut();
      expect(sent, ['你好']);
      expect(controller.text, isEmpty);
    });
  }
}
