import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/chat/composer.dart';
import 'package:ghostkey/chat/quota_feature.dart';
import 'package:ghostkey/chat/refusals.dart';
import 'package:ghostkey/chat/conversation.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/chat.dart';
import 'package:ghostkey/server/dto/media.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/errors.dart';

DocumentSummary doc(String id, String filename, {int? words = 100}) => DocumentSummary(
  id: id,
  kind: DocumentKind.chapter,
  filename: filename,
  version: 1,
  wordCount: words,
  updatedAt: '',
);

String words(int n) => List.generate(n, (i) => 'w$i').join(' ');

/// A composer over fakes: what was sent, what the gate says, what the turn
/// owner answers.
class Harness {
  Harness({this.exhausted = false, this.outcome = const SendDone(), this.spent = const [], this.busy = false});

  bool exhausted;
  bool busy;
  SendOutcome outcome;
  final List<String> spent;
  final List<(String, List<ChatAttachment>, String?)> sent = [];

  late final ComposerController composer = ComposerController(
    spentIds: () => spent,
    quotaFor: () => ChatQuotaFeature(feature: 'phantom_chat', exhausted: exhausted),
    sendTurn: (text, attachments, model) async {
      sent.add((text, attachments, model));
      return outcome;
    },
    isBusy: () => busy,
  );
}

void main() {
  group('attachments', () {
    test('a library picture attaches by item id, once, with no word count', () {
      final h = Harness();
      const picture = MediaItem(
        id: 'i1',
        kind: 'image',
        title: 'The mill',
        body: 'A mill at dusk.',
        bodyChars: 15,
        origin: 'author',
      );
      h.composer.attachItem(picture);
      h.composer.attachItem(picture);
      final attached = h.composer.attachments.single as FileAttachment;
      expect((attached.itemId, attached.title, attached.words), ('i1', 'The mill', null));
      expect(attached.toJson()['kind'], 'file');
    });

    test('mint ids across the session, never reusing a spent handle', () {
      final h = Harness(spent: ['a1', 'a2']);
      h.composer.attachChapter(doc('d1', 'One.md'));
      h.composer.attachChapter(doc('d2', 'Two.md'));
      expect(h.composer.attachments.map((a) => a.id), ['a3', 'a4']);
      expect(h.composer.attachedDocumentIds, {'d1', 'd2'});
    });
    test('the same chapter is attached once', () {
      final h = Harness();
      h.composer.attachChapter(doc('d1', 'One.md'));
      h.composer.attachChapter(doc('d1', 'One.md'));
      expect(h.composer.attachments.length, 1);
      expect(h.composer.attachments.single.title, 'One');
    });
    test('a short paste stays text, a long one becomes an attachment', () {
      final h = Harness();
      expect(h.composer.attachPaste('just a line'), isFalse);
      expect(h.composer.attachments, isEmpty);
      expect(h.composer.attachPaste('Title line\n${words(300)}'), isTrue);
      final paste = h.composer.attachments.single as PasteAttachment;
      expect(paste.id, 'a1');
      expect(paste.title, 'Title line');
      expect(paste.words, 302);
    });
    test('the paste interceptor lifts a long insertion out of the field', () {
      final h = Harness();
      const before = TextEditingValue(text: 'ask: ', selection: TextSelection.collapsed(offset: 5));
      final pasted = 'ask: ${words(260)}';
      final after = h.composer.pasteInterceptor.formatEditUpdate(
        before,
        TextEditingValue(
          text: pasted,
          selection: TextSelection.collapsed(offset: pasted.length),
        ),
      );
      expect(after.text, 'ask: ');
      expect(after.selection.baseOffset, 5);
      expect(h.composer.attachments.single, isA<PasteAttachment>());
    });
    test('the paste interceptor leaves typing alone', () {
      final h = Harness();
      const before = TextEditingValue(text: 'ab');
      const after = TextEditingValue(text: 'abc');
      expect(h.composer.pasteInterceptor.formatEditUpdate(before, after), after);
      expect(h.composer.attachments, isEmpty);
    });
  });

  group('the quota gate', () {
    test('ahead of the call: a spent counter refuses without sending or clearing', () async {
      final h = Harness(exhausted: true);
      h.composer.text.text = 'hello';
      final refusal = await h.composer.send(model: 'gpt-5-6-terra');
      expect(refusal, isA<QuotaRefusal>());
      expect((refusal! as QuotaRefusal).refused, isNull);
      expect(h.sent, isEmpty);
      expect(h.composer.text.text, 'hello');
    });
    test('a send clears the composer and hands everything to the turn', () async {
      final h = Harness();
      h.composer.text.text = '  hello  ';
      h.composer.attachChapter(doc('d1', 'One.md'));
      final refusal = await h.composer.send(model: 'sonnet-5');
      expect(refusal, isNull);
      expect(h.sent.single.$1, 'hello');
      expect(h.sent.single.$2.single, isA<ChapterAttachment>());
      expect(h.sent.single.$3, 'sonnet-5');
      expect(h.composer.text.text, isEmpty);
      expect(h.composer.attachments, isEmpty);
    });
    test('nothing to send is a no-op', () async {
      final h = Harness();
      expect(await h.composer.send(model: 'gpt-5-6-terra'), isNull);
      expect(h.sent, isEmpty);
      expect(h.composer.canSend, isFalse);
    });
    test("after the call: the server's 402 puts the message back and names its counter", () async {
      final refused = QuotaExceeded(
        feature: 'credits',
        label: 'Credits',
        plan: Plan.pro,
        allowance: 190,
        used: 190,
        periodEnd: '2026-09-14T00:00:00Z',
        upgradePlan: null,
        upgradeAllowance: null,
      );
      final h = Harness();
      h.outcome = SendRefused(ServerError('quota_exceeded', 402, null, null, null, refused));
      h.composer.text.text = 'my question';
      h.composer.attachChapter(doc('d1', 'One.md'));
      final refusal = await h.composer.send(model: 'fable-5');
      expect(refusal, isA<QuotaRefusal>());
      final quota = refusal! as QuotaRefusal;
      expect(quota.feature, 'credits');
      expect(quota.refused, same(refused));
      expect(h.composer.text.text, 'my question');
      expect(h.composer.attachments.single.id, 'a1');
    });
    test("after the call: the server's 403 is a plan notice with the server's words", () async {
      final h = Harness();
      h.outcome = SendRefused(
        ServerError('plan_insufficient', 403, null, const PlanDenial(label: 'Claude Fable 5', requiredPlan: 'pro')),
      );
      h.composer.text.text = 'q';
      final refusal = await h.composer.send(model: 'fable-5');
      expect(refusal, isA<PlanDenied>());
      final denied = refusal! as PlanDenied;
      expect(denied.what, 'Claude Fable 5');
      expect(denied.requiredPlan, Plan.pro);
      expect(h.composer.text.text, 'q');
    });
    test('an unpicked model goes as none, so the server default answers', () async {
      final h = Harness();
      h.composer.text.text = 'q';
      expect(await h.composer.send(), isNull);
      expect(h.sent.single.$3, isNull);
    });
    test("a send that didn't get there is not a refusal, and keeps the words to send again", () async {
      final h = Harness(outcome: const SendFailed());
      h.composer.text.text = 'q';
      h.composer.attachChapter(doc('d1', 'One.md'));
      expect(await h.composer.send(model: 'gpt-5-6-terra'), isNull);
      expect(h.composer.text.text, 'q');
      expect(h.composer.attachments, hasLength(1));
    });
    test('nothing goes while the conversation answers', () async {
      final h = Harness(busy: true);
      h.composer.text.text = 'q';
      expect(await h.composer.send(), isNull);
      expect(h.sent, isEmpty);
      expect(h.composer.text.text, 'q');
    });
  });

  group('an override', () {
    test('sends itself and leaves what the author is typing in the field', () async {
      final h = Harness();
      h.composer.text.text = 'half a thought';
      expect(await h.composer.send(override: '1. Yes'), isNull);
      expect(h.sent.single.$1, '1. Yes');
      expect(h.composer.text.text, 'half a thought');
    });
    test('refused, it comes back only into an empty field', () async {
      final h = Harness(outcome: SendRefused(ServerError('plan_insufficient', 403, null, null, null, null)));
      h.composer.text.text = 'half a thought';
      await h.composer.send(override: '1. Yes');
      expect(h.composer.text.text, 'half a thought');
      h.composer.text.clear();
      await h.composer.send(override: '1. Yes');
      expect(h.composer.text.text, '1. Yes');
    });
  });

  test('planOrNull reads only the ladder', () {
    expect(planOrNull('pro'), Plan.pro);
    expect(planOrNull('basic'), Plan.basic);
    expect(planOrNull('enterprise'), isNull);
    expect(planOrNull(null), isNull);
  });

  group('an arrival', () {
    test('a handed-off file attaches by id and title and goes with the ask', () async {
      final h = Harness();
      h.composer.attachItemRef(itemId: 'i9', title: 'chat.json');
      h.composer.attachItemRef(itemId: 'i9', title: 'chat.json');
      final attached = h.composer.attachments.single as FileAttachment;
      expect((attached.itemId, attached.title, attached.words), ('i9', 'chat.json', null));

      await h.composer.send(override: 'Help me process and import this file.');
      final (text, attachments, _) = h.sent.single;
      expect(text, 'Help me process and import this file.');
      expect((attachments.single as FileAttachment).itemId, 'i9');
      expect(h.composer.attachments, isEmpty);
    });
  });
}
