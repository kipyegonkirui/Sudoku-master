import 'package:flutter/material.dart';

class SudokuThemeData {
  final String id, name, description;
  final Color background, board, grid, strongGrid, selected, highlight, playerNumber, keypad, accent, givenNumber;
  // Screen styling: header bar, page gradient, and button text colour.
  final Color header, headerText, bgTop, bgBottom, buttonText;

  const SudokuThemeData({
    required this.id,
    required this.name,
    required this.description,
    required this.background,
    required this.board,
    required this.grid,
    required this.strongGrid,
    required this.selected,
    required this.highlight,
    required this.playerNumber,
    required this.keypad,
    required this.accent,
    required this.givenNumber,
    required this.header,
    required this.headerText,
    required this.bgTop,
    required this.bgBottom,
    required this.buttonText,
  });
}

class SudokuThemes {
  static const all = <SudokuThemeData>[
    SudokuThemeData(id:'classic',name:'Classic',description:'The familiar clean look',background:Color(0xFFFAF7FF),board:Colors.white,grid:Color(0xFFBDBDBD),strongGrid:Color(0xFF757575),selected:Color(0xFFDDE5FF),highlight:Color(0xFFBBDEFB),playerNumber:Color(0xFF3949AB),keypad:Color(0xFFE6E3FA),accent:Color(0xFF59659A),givenNumber:Colors.black,header:Color(0xFF59659A),headerText:Colors.white,bgTop:Color(0xFFFAF7FF),bgBottom:Color(0xFFEDE9F8),buttonText:Color(0xFF2B2F5A)),
    SudokuThemeData(id:'lavender',name:'Lavender Dream',description:'Soft purple and dreamy lilac',background:Color(0xFFF7F0FF),board:Color(0xFFFFFCFF),grid:Color(0xFFD4C3E8),strongGrid:Color(0xFF9575CD),selected:Color(0xFFE6D5FF),highlight:Color(0xFFF0E4FF),playerNumber:Color(0xFF7650B8),keypad:Color(0xFFE9DDF8),accent:Color(0xFF8E5BD5),givenNumber:Color(0xFF342641),header:Color(0xFF7650B8),headerText:Colors.white,bgTop:Color(0xFFC9A8F5),bgBottom:Color(0xFFF3EAFF),buttonText:Color(0xFF3B2466)),
    SudokuThemeData(id:'ocean',name:'Ocean Breeze',description:'Refreshing aqua and blue',background:Color(0xFFEAFBFF),board:Color(0xFFF8FEFF),grid:Color(0xFF9BCDD8),strongGrid:Color(0xFF3998B1),selected:Color(0xFFB8F0FA),highlight:Color(0xFFD9F6FC),playerNumber:Color(0xFF167E9D),keypad:Color(0xFFD4F3F9),accent:Color(0xFF19A4C6),givenNumber:Color(0xFF173846),header:Color(0xFF167E9D),headerText:Colors.white,bgTop:Color(0xFF2FB7D9),bgBottom:Color(0xFFD7F5FB),buttonText:Color(0xFF0E3C4D)),
    SudokuThemeData(id:'forest',name:'Forest Calm',description:'Sage greens and natural calm',background:Color(0xFFF1F8EF),board:Color(0xFFFFFEFA),grid:Color(0xFFB9CFB4),strongGrid:Color(0xFF658B5D),selected:Color(0xFFD1E8CB),highlight:Color(0xFFE4F2DF),playerNumber:Color(0xFF3D7540),keypad:Color(0xFFDCEED8),accent:Color(0xFF5E9D50),givenNumber:Color(0xFF273927),header:Color(0xFF2E6B3A),headerText:Colors.white,bgTop:Color(0xFF4FA845),bgBottom:Color(0xFFE4F5DC),buttonText:Color(0xFF1F3D22)),
    SudokuThemeData(id:'sunset',name:'Sunset Glow',description:'Warm peach and coral',background:Color(0xFFFFF4ED),board:Color(0xFFFFFCF9),grid:Color(0xFFE8C3B0),strongGrid:Color(0xFFC9794C),selected:Color(0xFFFFD9C5),highlight:Color(0xFFFFE9DC),playerNumber:Color(0xFFB85D31),keypad:Color(0xFFFFE0CA),accent:Color(0xFFE88742),givenNumber:Color(0xFF4A3024),header:Color(0xFFB85D31),headerText:Colors.white,bgTop:Color(0xFFF7913A),bgBottom:Color(0xFFFFE7CF),buttonText:Color(0xFF4A1F0E)),
    SudokuThemeData(id:'midnight',name:'Midnight',description:'Deep night with blue glow',background:Color(0xFF10182B),board:Color(0xFF18243A),grid:Color(0xFF435B7D),strongGrid:Color(0xFF6EA8FF),selected:Color(0xFF234A77),highlight:Color(0xFF203651),playerNumber:Color(0xFF72C5FF),keypad:Color(0xFF263958),accent:Color(0xFF50B9FF),givenNumber:Color(0xFFEAF2FF),header:Color(0xFF0F2344),headerText:Color(0xFF72C5FF),bgTop:Color(0xFF0B1224),bgBottom:Color(0xFF1A2A4A),buttonText:Color(0xFFEAF2FF)),
    SudokuThemeData(id:'candy',name:'Candy Pop',description:'Playful pink and mint',background:Color(0xFFFFF2F8),board:Color(0xFFFFFCFE),grid:Color(0xFFE4B8D1),strongGrid:Color(0xFFD35AA4),selected:Color(0xFFFFD7EF),highlight:Color(0xFFFFEAF6),playerNumber:Color(0xFFB84286),keypad:Color(0xFFF8D9EB),accent:Color(0xFFDE66AE),givenNumber:Color(0xFF4B243A),header:Color(0xFFB84286),headerText:Colors.white,bgTop:Color(0xFFF06BB0),bgBottom:Color(0xFFFFE3F2),buttonText:Color(0xFF5A1A3D)),
    SudokuThemeData(id:'zen',name:'Minimal Zen',description:'Warm paper and quiet tones',background:Color(0xFFF5F0E6),board:Color(0xFFFFFCF5),grid:Color(0xFFD2C9B9),strongGrid:Color(0xFF9C8E79),selected:Color(0xFFE8DCC8),highlight:Color(0xFFF1E8D9),playerNumber:Color(0xFF82705B),keypad:Color(0xFFE8DFD1),accent:Color(0xFF9B8062),givenNumber:Color(0xFF352E26),header:Color(0xFF82705B),headerText:Colors.white,bgTop:Color(0xFFE8DCC8),bgBottom:Color(0xFFF5F0E6),buttonText:Color(0xFF352E26)),
    SudokuThemeData(id:'sky',name:'Classic Blue',description:'Bright sky and clean blue grid',background:Color(0xFFEAF4FF),board:Color(0xFFF7FBFF),grid:Color(0xFFA9C4E6),strongGrid:Color(0xFF1F4E9A),selected:Color(0xFFB9D8FF),highlight:Color(0xFFDCEBFF),playerNumber:Color(0xFF1B3F8C),keypad:Color(0xFFCFE3FF),accent:Color(0xFF2F6FD6),givenNumber:Color(0xFF0D1B3E),header:Color(0xFF1E5BB8),headerText:Colors.white,bgTop:Color(0xFF4AA8F0),bgBottom:Color(0xFFD9EEFF),buttonText:Color(0xFF0D2A5C)),
  ];

  static SudokuThemeData byId(String id) => all.firstWhere((t) => t.id == id, orElse: () => all.first);
}
