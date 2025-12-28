const int gridRows = 13;
const int gridCols = 15;
const double tileSize = 32.0;

const List<String> staticBlocks = ['floor_block.png', 'hard_block.png'];

const Map<String, Map<String, List<String>>> playerAnimationFrames = {
  'p1': {
    'front': ['p1_front.png', 'p1_front1.png', 'p1_front2.png'],
    'back': ['p1_back.png', 'p1_back1.png', 'p1_back2.png'],
    'left': ['p1_left.png', 'p1_left1.png', 'p1_left2.png'],
    'right': ['p1_right.png', 'p1_right1.png', 'p1_right2.png'],
  },
  'p2': {
    'front': ['p2_front.png', 'p2_front1.png', 'p2_front2.png'],
    'back': ['p2_back.png', 'p2_back1.png', 'p2_back2.png'],
    'left': ['p2_left.png', 'p2_left1.png', 'p2_left2.png'],
    'right': ['p2_right.png', 'p2_right1.png', 'p2_right2.png'],
  },
  'p3': {
    'front': ['p3_front.png', 'p3_front1.png', 'p3_front2.png'],
    'back': ['p3_back.png', 'p3_back1.png', 'p3_back2.png'],
    'left': ['p3_left.png', 'p3_left1.png', 'p3_left2.png'],
    'right': ['p3_right.png', 'p3_right1.png', 'p3_right2.png'],
  },
  'p4': {
    'front': ['p4_front.png', 'p4_front1.png', 'p4_front2.png'],
    'back': ['p4_back.png', 'p4_back1.png', 'p4_back2.png'],
    'left': ['p4_left.png', 'p4_left1.png', 'p4_left2.png'],
    'right': ['p4_right.png', 'p4_right1.png', 'p4_right2.png'],
  },
};

const Map<String, List<String>> animationFrames = {
  'bomb': ['bomb1.png', 'bomb2.png', 'bomb3.png'],
  'explosion': ['explosion.png'],
  'soft_block': [
    's_block.png',
    's_block_destroyed1.png',
    's_block_destroyed2.png',
    's_block_destroyed3.png',
    's_block_destroyed4.png',
    's_block_destroyed5.png',
    's_block_destroyed6.png',
  ],
};
