// Win/loss sentences for the games without a case in rules_text.dart.
// Only rules active in [c] are mentioned; a zen or off setting adds no limit sentence.
String _i(Object? v) => v is num ? '${v.round()}' : '$v';

List<String> moreSentences(String id, Map<String, dynamic> c) {
  final limited = c['moveMode'] == 'challenge';
  String limit(String what) => limited
      ? 'Going over the $what limit loses the game.'
      : 'There is no limit, so take your time.';
  switch (id) {
    case 'simon':
      return [
        'Repeat the flashing sequence of ${_i(c['numberOfSquares'])} buttons; one wrong tap ends the game.',
      ];
    case 'slideandsolve':
      return [
        'Slide rows and columns until the grid matches the target; fewer moves is better.',
      ];
    case 'pathweaver':
      return [
        'Trace a path from the blue start to the red end around obstacles; you lose when no moves are left.',
        if (c['oneWayPaths'] == true)
          'One-way cells can only be crossed in the arrow direction.',
        if (c['powerUps'] == true)
          'Stepping on a power-up clears obstacles around it.',
      ];
    case 'binarylights':
      return [
        c['gameMode'] == 'pattern'
            ? 'Tapping a cell flips it and its neighbors; match the target pattern.'
            : 'Tapping a cell flips it and its neighbors; turn every light off.',
        if (limited)
          'You lose if you use more than twice the shortest solution.',
      ];
    case 'pattern_echo':
      return [
        'Memorize the lit cells, then tap them again; you have ${_i(c['lives'])} lives and each wrong tap costs one.',
        if (c['transformationMode'] != 'none')
          'Some patterns come back rotated or mirrored.',
      ];
    case 'missing_piece':
      return [
        'Memorize the grid, then pick the ${_i(c['initialHiddenCount'])} or more missing pieces; you have ${_i(c['lives'])} lives and each wrong pick costs one.',
      ];
    case 'sequence_trail':
      return [
        'Tap the numbers in order within ${_i(c['timeLimit'])} seconds each; you have ${_i(c['lives'])} lives, and a wrong tap or an expired timer costs one.',
        if (c['enableDecoys'] == true) 'Never tap an X.',
        if (c['enableMoving'] == true) 'Numbers teleport around the board.',
      ];
    case 'grid_painter':
      return [
        c['gameMode'] == 'picross'
            ? 'Paint the picture using only the row and column clues.'
            : 'Paint the grid to match the target blueprint.',
        limit('move'),
      ];
    case 'mirror_match':
      return [
        'Change cells until the grid mirrors across the ${c['symmetryType']} line.',
        limit('move'),
      ];
    case 'shape_shift':
      return [
        'Swap adjacent tiles until the grid matches the target colors.',
        limit('move'),
      ];
    case 'color_flood':
      return [
        'Flood the whole board with one color, starting from the top-left cell.',
        limit('move'),
      ];
    case 'grid_runner':
      return [
        'Collect ${_i(c['gemCount'])} gems; hitting a wall or your own trail ends the game.',
      ];
    case 'chain_reaction':
      return [
        'Tap to start explosions that clear the whole board.',
        limited ? 'Running out of taps loses the game.' : 'Taps are unlimited.',
      ];
    case 'rotate_matrix':
      return [
        'Spin quadrants until the grid matches the target pattern.',
        limit('move'),
      ];
    case 'gravity_shift':
      return [
        'Tilt the board so tiles slide into the target pattern.',
        limit('move'),
      ];
    case 'pulse':
      return ['Tap in time with the wave; a mistake ends the game.'];
    case 'grid_miner':
      return [
        'Collect every resource on the grid.',
        if (limited)
          'Moving costs energy and hazards cost more; running out of energy or moves loses the game.',
      ];
    case 'cluster':
      return [
        'Swap tiles to build one connected cluster of a color.',
        limited
            ? 'Running out of swaps loses the game.'
            : 'Swaps are unlimited.',
      ];
  }
  return const [];
}
