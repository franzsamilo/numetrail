enum SkillTag {
  setsUnion,
  setsIntersection,
  setsDifference,
  setsSubset,
  realsIntegers,
  realsRationals,
  realsOrder,
  algebraSimplify,
  algebraEvaluate,
  algebraLikeTerms,
  equationsSolve,
  equationsTranslate,
  measurementConvert,
  measurementArea,
  measurementPerimeter;

  String get tag => switch (this) {
        SkillTag.setsUnion => 'sets.union',
        SkillTag.setsIntersection => 'sets.intersection',
        SkillTag.setsDifference => 'sets.difference',
        SkillTag.setsSubset => 'sets.subset',
        SkillTag.realsIntegers => 'reals.integers',
        SkillTag.realsRationals => 'reals.rationals',
        SkillTag.realsOrder => 'reals.order',
        SkillTag.algebraSimplify => 'algebra.simplify',
        SkillTag.algebraEvaluate => 'algebra.evaluate',
        SkillTag.algebraLikeTerms => 'algebra.likeTerms',
        SkillTag.equationsSolve => 'equations.solve',
        SkillTag.equationsTranslate => 'equations.translate',
        SkillTag.measurementConvert => 'measurement.convert',
        SkillTag.measurementArea => 'measurement.area',
        SkillTag.measurementPerimeter => 'measurement.perimeter',
      };

  static SkillTag fromTag(String t) {
    for (final value in SkillTag.values) {
      if (value.tag == t) return value;
    }
    throw ArgumentError('Unknown SkillTag: "$t"');
  }
}
