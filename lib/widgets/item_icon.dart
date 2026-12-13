import 'package:flutter/material.dart';

/// A colourful icon for each product, picked from words in its name or category (no pictures needed).
class ItemIcon extends StatelessWidget {
  final String name;
  final String category;
  final double size;
  const ItemIcon({super.key, required this.name, this.category = '', this.size = 44});

  static const _rules = <(List<String>, String, Color)>[
    (['tomato'], '🍅', Color(0xFFFFE4E1)),
    (['cherry', 'cherries'], '🍒', Color(0xFFFFE4EC)),
    (['strawberr'], '🍓', Color(0xFFFFE4EC)),
    (['raspberr', 'blackberr', 'blueberr', 'berry', 'berries', 'currant'], '🫐', Color(0xFFE8E6FF)),
    (['grape'], '🍇', Color(0xFFEDE4FF)),
    (['lemon', 'lime'], '🍋', Color(0xFFFFF8D6)),
    (['orange', 'clementine', 'satsuma', 'mandarin', 'tangerine'], '🍊', Color(0xFFFFEEDB)),
    (['banana'], '🍌', Color(0xFFFFF8D6)),
    (['apple'], '🍎', Color(0xFFFFE4E1)),
    (['pear'], '🍐', Color(0xFFEFF8DC)),
    (['peach', 'nectarine', 'apricot'], '🍑', Color(0xFFFFEBDD)),
    (['melon', 'watermelon'], '🍉', Color(0xFFE6F7E9)),
    (['pineapple'], '🍍', Color(0xFFFFF5D6)),
    (['mango', 'papaya'], '🥭', Color(0xFFFFEFD6)),
    (['kiwi'], '🥝', Color(0xFFEAF6DD)),
    (['coconut'], '🥥', Color(0xFFF3ECE6)),
    (['avocado'], '🥑', Color(0xFFE7F3DE)),
    (['potato', 'potatoes'], '🥔', Color(0xFFF6EEDF)),
    (['sweet potato', 'yam'], '🍠', Color(0xFFFFE9DB)),
    (['carrot'], '🥕', Color(0xFFFFEBD9)),
    (['onion', 'shallot'], '🧅', Color(0xFFF7EEE6)),
    (['garlic'], '🧄', Color(0xFFF6F2EA)),
    (['chilli', 'chili', 'jalapeno'], '🌶️', Color(0xFFFFE2E0)),
    (['pepper'], '🫑', Color(0xFFE5F5E0)),
    (['cucumber', 'courgette', 'zucchini'], '🥒', Color(0xFFE5F5E0)),
    (['aubergine', 'eggplant'], '🍆', Color(0xFFEDE4FF)),
    (['broccoli', 'tenderstem'], '🥦', Color(0xFFE2F4E0)),
    (['lettuce', 'iceberg', 'cos', 'romaine', 'gem', 'rocket', 'spinach', 'cabbage', 'kale', 'chard', 'salad', 'leaf', 'leaves', 'endive', 'radicchio'], '🥬', Color(0xFFE2F4E0)),
    (['corn', 'sweetcorn'], '🌽', Color(0xFFFFF5D6)),
    (['mushroom'], '🍄', Color(0xFFF3ECE6)),
    (['ginger'], '🫚', Color(0xFFF7EEDF)),
    (['herb', 'basil', 'parsley', 'coriander', 'mint', 'thyme', 'rosemary', 'sage', 'dill', 'chive', 'tarragon', 'oregano'], '🌿', Color(0xFFE2F4E0)),
    (['bean', 'pea', 'mangetout', 'okra', 'asparagus'], '🫛', Color(0xFFE2F4E0)),
    (['olive'], '🫒', Color(0xFFEAF0DC)),
    (['nut', 'almond', 'walnut', 'pistachio', 'hazelnut', 'peanut'], '🥜', Color(0xFFF6EEDF)),
    (['egg'], '🥚', Color(0xFFFFF8EC)),
    (['milk', 'cream', 'yoghurt', 'yogurt'], '🥛', Color(0xFFEFF5FF)),
    (['butter'], '🧈', Color(0xFFFFF8D6)),
    (['cheese', 'mozzarella', 'parmesan', 'cheddar', 'feta', 'burrata', 'ricotta', 'mascarpone'], '🧀', Color(0xFFFFF5D6)),
    (['bread', 'baguette', 'bun', 'roll', 'ciabatta', 'focaccia', 'brioche'], '🍞', Color(0xFFF7EEDF)),
    (['flour', 'rice', 'pasta', 'grain', 'sugar', 'salt'], '🌾', Color(0xFFF7F1E3)),
    (['oil', 'vinegar'], '🫙', Color(0xFFFFF5D6)),
    (['fish', 'salmon', 'tuna', 'cod', 'prawn', 'shrimp', 'seafood'], '🐟', Color(0xFFE6F1FF)),
    (['chicken', 'beef', 'lamb', 'pork', 'meat', 'bacon', 'ham', 'sausage'], '🥩', Color(0xFFFFE6E6)),
    (['juice', 'drink', 'water', 'soda'], '🧃', Color(0xFFEFF5FF)),
    (['flower', 'edible'], '🌸', Color(0xFFFFE8F3)),
    (['fruit'], '🍎', Color(0xFFFFE4E1)),
    (['veg', 'vegetable'], '🥕', Color(0xFFE2F4E0)),
    (['dairy'], '🥛', Color(0xFFEFF5FF)),
    (['dry', 'store', 'grocery', 'groceries'], '🛒', Color(0xFFF3F0FA)),
  ];

  static (String, Color) pick(String name, String category) {
    final n = name.toLowerCase();
    for (final r in _rules) {
      if (r.$1.any((w) => n.contains(w))) return (r.$2, r.$3);
    }
    final c = category.toLowerCase();
    for (final r in _rules) {
      if (r.$1.any((w) => c.contains(w))) return (r.$2, r.$3);
    }
    return ('🧺', const Color(0xFFF3F0FA));
  }

  @override
  Widget build(BuildContext context) {
    final (emoji, bg) = pick(name, category);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.3)),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.55)),
    );
  }
}
