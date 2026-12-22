/// One-line "why you lost" + "next time" tip for loss banners.
class LossText {
  LossText._();

  static const sequenceTrail =
      'Out of lives: a number was tapped out of order or ran out of time. '
      'Next time: find the next number before you tap.';

  static const patternEcho =
      'Out of lives: you tapped a cell that was not in the pattern. '
      'Next time: memorize the shape, not single cells.';

  static const missingPiece =
      'Out of lives: you picked the wrong piece too many times. '
      'Next time: look for the row or column rule first.';

  static String sumGrid(int score) =>
      'Time is up! Final Score: $score. '
      'Next time: take quick small sums first, then the big ones.';
}
