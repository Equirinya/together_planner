// Firestore marks its snapshot types @sealed; faking them is fine in a test.
// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/recipes/services/meal_plan_service.dart';
import 'package:couple_planner/features/recipes/services/swipe_session_service.dart';

// Just enough of Firestore's snapshot types to run the fromSnapshot factories.
class _Ref extends Fake implements DocumentReference<Map<String, dynamic>> {}

class _Snap extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snap(this.id, this._data);
  @override
  final String id;
  final Map<String, dynamic>? _data;
  @override
  Map<String, dynamic>? data() => _data;
  @override
  DocumentReference<Map<String, dynamic>> get reference => _Ref();
}

SwipeCard card(String id) => SwipeCard(cardId: id, source: MealPlanSource.own, name: id);

SwipeSession session(List<String> cardIds) => SwipeSession.fromSnapshot(_Snap('s1', {
      'deck': [for (final id in cardIds) card(id).toJson()],
    }));

SwipeVote vote(String uid,
        {List<String> loves = const [],
        List<String> likes = const [],
        List<String> dislikes = const [],
        List<String> seen = const []}) =>
    SwipeVote(
      uid: uid,
      choices: {
        for (final id in dislikes) id: SwipeChoice.dislike,
        for (final id in likes) id: SwipeChoice.like,
        for (final id in loves) id: SwipeChoice.love,
      },
      seen: seen.toSet(),
      finished: true,
    );

SwipeRanked ranked(String id, double score,
        {List<String> loved = const [], List<String> liked = const []}) =>
    SwipeRanked(
      card: card(id),
      score: score,
      likedBy: {...loved, ...liked}.toList(),
      lovedBy: loved,
      dislikedBy: const [],
      seenBy: 2,
    );

List<String> ids(List<SwipeRanked> list) => [for (final r in list) r.card.cardId];

void main() {
  group('deck sizing and date keys', () {
    test('swipeDeckSize grows with the days and stays within bounds', () {
      expect(swipeDeckSize(0), kSwipeMinDeck);
      expect(swipeDeckSize(3), kSwipeDeckBase + 3 * kSwipeCardsPerDay);
      expect(swipeDeckSize(30), kSwipeMaxDeck);
    });

    test('swipeDateKey pads month and day', () {
      expect(swipeDateKey(DateTime(2026, 3, 5, 18, 30)), '2026-03-05');
    });
  });

  group('SwipeCard', () {
    test('survives a json round trip', () {
      const original = SwipeCard(
        cardId: 'c1',
        source: MealPlanSource.public,
        publicRecipeId: 'p1',
        name: 'Soup',
        image: 'img.jpg',
        dietary: ['Vegan'],
        time: 30,
      );
      final copy = SwipeCard.fromJson(original.toJson());
      expect(copy.toJson(), original.toJson());
    });

    test('anything but own is read as public', () {
      expect(SwipeCard.fromJson({'source': 'own'}).source, MealPlanSource.own);
      expect(SwipeCard.fromJson({'source': 'new'}).source, MealPlanSource.public);
    });

    test('toSlot carries the recipe over to a meal plan day', () {
      final slot = SwipeCard.fromJson({'source': 'own', 'recipeId': 'r1', 'name': 'Pasta'})
          .toSlot(DateTime(2026, 1, 2));
      expect(slot.recipeId, 'r1');
      expect(slot.name, 'Pasta');
      expect(slot.date, DateTime(2026, 1, 2));
      expect(slot.source, MealPlanSource.own);
    });
  });

  group('SwipeSession.fromSnapshot', () {
    test('reads dates, defaults and progress', () {
      final s = SwipeSession.fromSnapshot(_Snap('s1', {
        'status': 'ready',
        'dates': ['2026-03-05', '2026-03-06'],
        'participants': ['a', 'b'],
        'finished': ['a'],
      }));
      expect(s.status, SwipeSessionStatus.ready);
      expect(s.dates, [DateTime(2026, 3, 5), DateTime(2026, 3, 6)]);
      expect(s.people, 2);
      expect(s.everyoneFinished, isFalse);
      expect(s.remainingCount, 1);
      expect(s.hasFinished('a'), isTrue);
      expect(s.isSolo, isFalse);
      expect(s.assignment, isNull);
    });

    test('an unknown status means still collecting', () {
      expect(session([]).status, SwipeSessionStatus.collecting);
      expect(statusToString(SwipeSessionStatus.cancelled), 'cancelled');
    });

    test('expires once expiresAt has passed', () {
      final past = DateTime.now().subtract(const Duration(minutes: 1));
      final future = DateTime.now().add(const Duration(days: 1));
      expect(SwipeSession.fromSnapshot(_Snap('s', {'expiresAt': Timestamp.fromDate(past)})).isExpired, isTrue);
      expect(SwipeSession.fromSnapshot(_Snap('s', {'expiresAt': Timestamp.fromDate(future)})).isExpired, isFalse);
      expect(session([]).isExpired, isFalse);
    });

    test('SwipeVote.fromSnapshot reads the three choice lists', () {
      final v = SwipeVote.fromSnapshot(_Snap('a', {
        'loves': ['c1'],
        'likes': ['c2'],
        'dislikes': ['c3'],
        'seen': ['c1', 'c2', 'c3', 'c4'],
        'finishedAt': Timestamp.now(),
      }));
      expect(v.uid, 'a');
      expect(v.choices, {'c1': SwipeChoice.love, 'c2': SwipeChoice.like, 'c3': SwipeChoice.dislike});
      expect(v.seen, hasLength(4));
      expect(v.finished, isTrue);
    });
  });

  group('rankSwipeSession', () {
    test('a love counts double', () {
      final result = rankSwipeSession(session(['c1', 'c2', 'c3']), [
        vote('a', loves: ['c1'], likes: ['c2'], dislikes: ['c3']),
        vote('b', likes: ['c1'], dislikes: ['c2', 'c3']),
      ]);
      expect(ids(result), ['c1', 'c2', 'c3']);
      expect(result[0].score, 1.5);
      expect(result[0].likedBy, ['a', 'b']);
      expect(result[0].lovedBy, ['a']);
      expect(result[1].score, 0.5);
      expect(result[2].dislikedBy, ['a', 'b']);
    });

    test('a card nobody got to is not punished for it', () {
      // b gave up after the first card, so c2 was only ever seen by a.
      final result = rankSwipeSession(session(['c1', 'c2']), [
        vote('a', likes: ['c1', 'c2']),
        vote('b', dislikes: ['c1']),
      ]);
      expect(ids(result), ['c2', 'c1']);
      expect(result[0].score, 1.0);
      expect(result[0].seenBy, 1);
    });

    test('seen without a choice still counts as seen', () {
      final result = rankSwipeSession(session(['c1']), [
        vote('a', likes: ['c1']),
        vote('b', seen: ['c1']),
      ]);
      expect(result.single.seenBy, 2);
      expect(result.single.score, 0.5);
    });

    test('ties break on fewer dislikes, then on deck order', () {
      final result = rankSwipeSession(session(['c1', 'c2', 'c3', 'c4']), [
        vote('a', likes: ['c1', 'c2', 'c3']),
        vote('b', dislikes: ['c1'], seen: ['c2', 'c3']),
      ]);
      expect(ids(result), ['c2', 'c3', 'c1', 'c4']);
    });

    test('an unseen card scores zero without dividing by zero', () {
      final result = rankSwipeSession(session(['c1']), []);
      expect(result.single.score, 0);
      expect(result.single.seenBy, 0);
      expect(result.single.hasAnyLike, isFalse);
    });
  });

  group('selectFairPlan', () {
    test('the higher score always wins', () {
      final plan = selectFairPlan(
        ranked: [
          ranked('p', 3, loved: ['a']),
          ranked('q', 2, loved: ['a']),
          ranked('r', 1, loved: ['b']),
        ],
        participants: ['a', 'b'],
        slots: 2,
      );
      expect(ids(plan), ['p', 'q']);
    });

    test('among equal scores, the person with no loved recipe goes first', () {
      final plan = selectFairPlan(
        ranked: [
          ranked('p', 3, loved: ['a']),
          ranked('q', 2, loved: ['a']),
          ranked('r', 2, loved: ['b']),
        ],
        participants: ['a', 'b'],
        slots: 2,
      );
      expect(ids(plan), ['p', 'r']);
    });

    test('likes settle a tie that loves cannot', () {
      final plan = selectFairPlan(
        ranked: [
          ranked('p', 2, liked: ['a']),
          ranked('q', 1, liked: ['a']),
          ranked('r', 1, liked: ['b']),
        ],
        participants: ['a', 'b'],
        slots: 2,
      );
      expect(ids(plan), ['p', 'r']);
    });

    test('an equally fair candidate never displaces the earlier one', () {
      final plan = selectFairPlan(
        ranked: [
          ranked('q', 2, loved: ['b']),
          ranked('r', 2, loved: ['b']),
        ],
        participants: ['a', 'b'],
        slots: 1,
      );
      expect(ids(plan), ['q']);
    });

    test('a recipe nobody liked is left out even with days to fill', () {
      final plan = selectFairPlan(
        ranked: [ranked('p', 1, liked: ['a']), ranked('q', 0)],
        participants: ['a', 'b'],
        slots: 3,
      );
      expect(ids(plan), ['p']);
    });
  });
}
