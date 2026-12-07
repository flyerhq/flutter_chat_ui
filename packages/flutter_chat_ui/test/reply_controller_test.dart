import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'selection and cancellation notify synchronously without a widget binding',
    () {
      final replies = ReplyController();
      addTearDown(replies.dispose);
      final observed = <String?>[];
      replies.addListener(() => observed.add(replies.targetId));
      replies.start('b');
      replies.cancel();
      expect(replies.targetId, isNull);
      expect(observed, ['b', null]);
    },
  );
}
