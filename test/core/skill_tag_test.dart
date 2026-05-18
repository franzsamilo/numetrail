import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/types/skill_tag.dart';

void main() {
  group('SkillTag', () {
    test('every value round-trips through tag / fromTag', () {
      for (final value in SkillTag.values) {
        expect(SkillTag.fromTag(value.tag), equals(value));
      }
    });

    test('tag strings match the documented dotted format', () {
      expect(SkillTag.setsUnion.tag, 'sets.union');
      expect(SkillTag.setsIntersection.tag, 'sets.intersection');
      expect(SkillTag.setsDifference.tag, 'sets.difference');
      expect(SkillTag.setsSubset.tag, 'sets.subset');
      expect(SkillTag.realsIntegers.tag, 'reals.integers');
      expect(SkillTag.realsRationals.tag, 'reals.rationals');
      expect(SkillTag.realsOrder.tag, 'reals.order');
      expect(SkillTag.algebraSimplify.tag, 'algebra.simplify');
      expect(SkillTag.algebraEvaluate.tag, 'algebra.evaluate');
      expect(SkillTag.algebraLikeTerms.tag, 'algebra.likeTerms');
      expect(SkillTag.equationsSolve.tag, 'equations.solve');
      expect(SkillTag.equationsTranslate.tag, 'equations.translate');
      expect(SkillTag.measurementConvert.tag, 'measurement.convert');
      expect(SkillTag.measurementArea.tag, 'measurement.area');
      expect(SkillTag.measurementPerimeter.tag, 'measurement.perimeter');
    });

    test('all 15 values are present', () {
      expect(SkillTag.values.length, 15);
    });

    test('fromTag throws ArgumentError on unknown string', () {
      expect(() => SkillTag.fromTag('bogus'), throwsA(isA<ArgumentError>()));
      expect(() => SkillTag.fromTag(''), throwsA(isA<ArgumentError>()));
      expect(
        () => SkillTag.fromTag('sets.UNION'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
