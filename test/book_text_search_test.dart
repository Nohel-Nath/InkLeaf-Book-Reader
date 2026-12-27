import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/book_text_search.dart';

void main() {
  List<SearchHit> find(String text, String query, {int page = 1}) =>
      BookTextSearch.findInPage(page: page, pageText: text, query: query);

  group('BookTextSearch.findInPage', () {
    test('finds a word whatever its case', () {
      final hits = find('Price Elasticity of demand', 'ELASTICITY');
      expect(hits, hasLength(1));
      expect(hits.single.match, 'Elasticity');
    });

    test('finds every match, in reading order, without overlapping', () {
      final hits = find('aaaa', 'aa');
      expect(hits, hasLength(2));

      final several = find('tea and rice and tea', 'tea', page: 7);
      expect(several, hasLength(2));
      expect(several.every((hit) => hit.page == 7), isTrue);
      expect(several.first.before, '');
      expect(several.last.before, 'tea and rice and ');
    });

    test('line breaks and repeated spaces count as one space', () {
      final hits = find('demand is\n  elastic here', 'is elastic');
      expect(hits, hasLength(1));
      expect(hits.single.match, 'is elastic');
    });

    test('a query is trimmed and its spacing is normalized too', () {
      expect(find('demand is elastic', '  is   elastic '), hasLength(1));
    });

    test('a query shorter than two letters finds nothing', () {
      expect(find('abc', 'a'), isEmpty);
      expect(find('abc', ' '), isEmpty);
      expect(find('abc', ''), isEmpty);
    });

    test('a page with no text, or no match, finds nothing', () {
      expect(find('', 'tea'), isEmpty);
      expect(find('   \n ', 'tea'), isEmpty);
      expect(find('rice and wheat', 'tea'), isEmpty);
    });

    test('a short page keeps all its text around the match, with no dots', () {
      final hit = find('Tea matters', 'matters').single;
      expect(hit.before, 'Tea ');
      expect(hit.match, 'matters');
      expect(hit.after, '');
    });

    test('a long page is cut around the match with dots on the cut sides', () {
      final text = '${'a' * 100} needle ${'b' * 100}';
      final hit = find(text, 'needle').single;

      expect(hit.before.startsWith('…'), isTrue);
      expect(hit.after.endsWith('…'), isTrue);
      // The dots, then the 40 characters before the match.
      expect(hit.before.length, 1 + BookTextSearch.snippetContext);
      expect(hit.after.length, BookTextSearch.snippetContext + 1);
      expect(hit.match, 'needle');
    });

    test('a match at the very start or end has no dots on that side', () {
      final text = 'needle ${'b' * 100}';
      final start = find(text, 'needle').single;
      expect(start.before, '');
      expect(start.after.endsWith('…'), isTrue);

      final end = find('${'a' * 100} needle', 'needle').single;
      expect(end.before.startsWith('…'), isTrue);
      expect(end.after, '');
    });
  });
}
