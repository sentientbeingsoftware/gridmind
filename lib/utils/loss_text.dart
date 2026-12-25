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

  static String binaryLights(int limit) =>
      'Failed! Exceeded move limit of $limit! '
      'Next time: work out which lights a tap flips before you tap.';

  static String colorFlood(int limit) =>
      'Failed! Exceeded move limit of $limit! '
      'Next time: pick the colour that swallows the most cells.';

  static String gridPainter(int limit) =>
      'Failed! Exceeded move limit of $limit! '
      'Next time: plan the order so each brush stroke counts twice.';

  static String shapeShift(int limit) =>
      'Failed! Exceeded move limit of $limit! '
      'Next time: fix the biggest mismatch first.';

  static String mirrorMatch(int limit) =>
      'Failed! Exceeded move limit of $limit! '
      'Next time: compare both halves before you flip.';

  static String simon(int score) =>
      'Wrong move! Final score: $score. '
      'Next time: say the sequence under your breath as it plays.';

  static String collapse(int score) =>
      'Out of moves! Final Score: $score. '
      'Next time: clear big groups, not pairs.';

  static String pulse(int score) =>
      'Game Over! Final Score: $score. '
      'Next time: watch the rhythm and tap on the beat.';

  static const gridRunner =
      'Crashed! You ran into a wall or hazard. '
      'Next time: trace the whole path before you turn.';

  static const rotateMatrix =
      'Move limit exceeded! '
      'Next time: fix one row or column at a time.';

  static const gravityShift =
      'Move limit exceeded! '
      'Next time: picture where every piece slides before you tilt.';

  static const pathWeaver =
      'No more moves! You boxed yourself in. '
      'Next time: keep an exit open as you weave.';

  static const wordSearch =
      'Out of Time! Some words were still hidden. '
      'Next time: scan for long words first.';

  static const chainReaction =
      'Out of taps! Some cells never popped. '
      'Next time: start the tap that triggers the longest chain.';

  static const cluster =
      'Out of Swaps! The target cluster was not reached. '
      'Next time: swap toward one big group.';

  static String gridMiner({required bool energy}) => energy
      ? 'Out of Energy! '
          'Next time: take short routes to the resources.'
      : 'Out of Moves! '
          'Next time: grab nearby resources before far ones.';

  static String territory({required bool bust}) => bust
      ? 'Bust! You went over the target. '
          'Next time: stop claiming cells when you are close.'
      : 'Game Over - No more moves. '
          'Next time: leave room to keep claiming.';
}
