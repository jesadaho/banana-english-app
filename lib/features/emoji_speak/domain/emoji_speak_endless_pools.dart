import 'dart:math';

import 'emoji_speak_endless_meanings.dart';
import 'emoji_speak_endless_rules.dart';
import 'emoji_speak_pools.dart';
import 'emoji_speak_world_map.dart';

/// One endless round item (runtime letter hints; accepted STT variants).
class EndlessItem {
  const EndlessItem({
    required this.emoji,
    required this.answer,
    required this.acceptedAnswers,
    this.meaningTh = '',
  });

  final String emoji;
  final String answer;
  final List<String> acceptedAnswers;
  final String meaningTh;

  EndlessItem withMeaning(String meaning) => EndlessItem(
        emoji: emoji,
        answer: answer,
        acceptedAnswers: acceptedAnswers,
        meaningTh: meaning,
      );
}

/// Learned / Challenge / Expert decks + deal helpers for Endless.
abstract final class EmojiSpeakEndlessPools {
  static const seedLearnedPoolId = 'emoji_speak_first_contact';

  /// Opening rounds: concrete nouns from Foundation ch.1–8 that one emoji
  /// shows clearly.
  static const starter = <EndlessItem>[
    EndlessItem(emoji: "🍎", answer: "apple", acceptedAnswers: ["apple", "an apple"], meaningTh: 'แอปเปิล'),
    EndlessItem(emoji: "🍌", answer: "banana", acceptedAnswers: ["banana", "a banana"], meaningTh: 'กล้วย'),
    EndlessItem(emoji: "🐱", answer: "cat", acceptedAnswers: ["cat", "a cat"], meaningTh: 'แมว'),
    EndlessItem(emoji: "🐶", answer: "dog", acceptedAnswers: ["dog", "a dog"], meaningTh: 'สุนัข'),
    EndlessItem(emoji: "🐟", answer: "fish", acceptedAnswers: ["fish", "a fish"], meaningTh: 'ปลา'),
    EndlessItem(emoji: "🐘", answer: "elephant", acceptedAnswers: ["elephant", "an elephant"], meaningTh: 'ช้าง'),
    EndlessItem(emoji: "📖", answer: "book", acceptedAnswers: ["book", "a book"], meaningTh: 'หนังสือ'),
    EndlessItem(emoji: "🎒", answer: "bag", acceptedAnswers: ["bag", "a bag", "backpack"], meaningTh: 'กระเป๋า'),
    EndlessItem(emoji: "✏️", answer: "pencil", acceptedAnswers: ["pencil", "a pencil", "pen"], meaningTh: 'ดินสอ'),
    EndlessItem(emoji: "📱", answer: "phone", acceptedAnswers: ["phone", "a phone", "mobile phone"], meaningTh: 'โทรศัพท์'),
    EndlessItem(emoji: "🔑", answer: "key", acceptedAnswers: ["key", "a key"], meaningTh: 'กุญแจ'),
    EndlessItem(emoji: "⌚", answer: "watch", acceptedAnswers: ["watch", "a watch"], meaningTh: 'นาฬิกาข้อมือ'),
    EndlessItem(emoji: "☕", answer: "coffee", acceptedAnswers: ["coffee", "cup", "a cup"], meaningTh: 'กาแฟ'),
    EndlessItem(emoji: "💧", answer: "water", acceptedAnswers: ["water"], meaningTh: 'น้ำ'),
    EndlessItem(emoji: "🍕", answer: "pizza", acceptedAnswers: ["pizza"], meaningTh: 'พิซซ่า'),
    EndlessItem(emoji: "🥚", answer: "egg", acceptedAnswers: ["egg", "an egg"], meaningTh: 'ไข่'),
    EndlessItem(emoji: "🚗", answer: "car", acceptedAnswers: ["car", "a car"], meaningTh: 'รถยนต์'),
    EndlessItem(emoji: "🚌", answer: "bus", acceptedAnswers: ["bus", "a bus"], meaningTh: 'รถบัส'),
    EndlessItem(emoji: "🏠", answer: "house", acceptedAnswers: ["house", "a house", "home"], meaningTh: 'บ้าน'),
    EndlessItem(emoji: "🌳", answer: "tree", acceptedAnswers: ["tree", "a tree"], meaningTh: 'ต้นไม้'),
    EndlessItem(emoji: "☀️", answer: "sun", acceptedAnswers: ["sun", "the sun", "sunny"], meaningTh: 'ดวงอาทิตย์'),
    EndlessItem(emoji: "🌙", answer: "moon", acceptedAnswers: ["moon", "the moon"], meaningTh: 'ดวงจันทร์'),
    EndlessItem(emoji: "⚽", answer: "ball", acceptedAnswers: ["ball", "a ball", "football", "soccer ball"], meaningTh: 'ลูกบอล'),
    EndlessItem(emoji: "👶", answer: "baby", acceptedAnswers: ["baby", "a baby"], meaningTh: 'ทารก'),
    EndlessItem(emoji: "👩‍🏫", answer: "teacher", acceptedAnswers: ["teacher", "a teacher"], meaningTh: 'ครู'),
    EndlessItem(emoji: "👨‍⚕️", answer: "doctor", acceptedAnswers: ["doctor", "a doctor"], meaningTh: 'หมอ'),
    EndlessItem(emoji: "1️⃣", answer: "one", acceptedAnswers: ["one", "1"], meaningTh: 'หนึ่ง'),
    EndlessItem(emoji: "2️⃣", answer: "two", acceptedAnswers: ["two", "2"], meaningTh: 'สอง'),
    EndlessItem(emoji: "3️⃣", answer: "three", acceptedAnswers: ["three", "3"], meaningTh: 'สาม'),
    EndlessItem(emoji: "❤️", answer: "heart", acceptedAnswers: ["heart", "love", "a heart"], meaningTh: 'หัวใจ'),
  ];

  /// World-map words one emoji cannot show (grammar / abstract / letters).
  /// Kept out of Endless so a round is always guessable from the picture.
  static const unguessable = <String>{
    'live', 'work', 'meet', 'nice', 'good', 'is', 'have', 'myself', 'o',
    'am', 'pm', 'noon', 'midnight', 'like', 'want', 'need', 'help', 'price',
    'cheap', 'expensive', 'meeting', 'job', 'name', 'person', 'country', 'city',
  };

  static const challenge = <EndlessItem>[
    EndlessItem(emoji: "🦒", answer: "giraffe", acceptedAnswers: ["giraffe"]),
    EndlessItem(emoji: "🦓", answer: "zebra", acceptedAnswers: ["zebra"]),
    EndlessItem(emoji: "🦘", answer: "kangaroo", acceptedAnswers: ["kangaroo"]),
    EndlessItem(emoji: "🦔", answer: "hedgehog", acceptedAnswers: ["hedgehog"]),
    EndlessItem(emoji: "🦦", answer: "otter", acceptedAnswers: ["otter"]),
    EndlessItem(emoji: "🦥", answer: "sloth", acceptedAnswers: ["sloth"]),
    EndlessItem(emoji: "🦩", answer: "flamingo", acceptedAnswers: ["flamingo"]),
    EndlessItem(emoji: "🦚", answer: "peacock", acceptedAnswers: ["peacock"]),
    EndlessItem(emoji: "🦜", answer: "parrot", acceptedAnswers: ["parrot"]),
    EndlessItem(emoji: "🦉", answer: "owl", acceptedAnswers: ["owl"]),
    EndlessItem(emoji: "🦇", answer: "bat", acceptedAnswers: ["bat"]),
    EndlessItem(
        emoji: "🦋", answer: "butterfly", acceptedAnswers: ["butterfly"]),
    EndlessItem(emoji: "🐌", answer: "snail", acceptedAnswers: ["snail"]),
    EndlessItem(emoji: "🦂", answer: "scorpion", acceptedAnswers: ["scorpion"]),
    EndlessItem(emoji: "🦞", answer: "lobster", acceptedAnswers: ["lobster"]),
    EndlessItem(emoji: "🦀", answer: "crab", acceptedAnswers: ["crab"]),
    EndlessItem(emoji: "🦑", answer: "squid", acceptedAnswers: ["squid"]),
    EndlessItem(emoji: "🐙", answer: "octopus", acceptedAnswers: ["octopus"]),
    EndlessItem(emoji: "🦈", answer: "shark", acceptedAnswers: ["shark"]),
    EndlessItem(
        emoji: "🐊", answer: "crocodile", acceptedAnswers: ["crocodile"]),
    EndlessItem(emoji: "🥑", answer: "avocado", acceptedAnswers: ["avocado"]),
    EndlessItem(emoji: "🥦", answer: "broccoli", acceptedAnswers: ["broccoli"]),
    EndlessItem(emoji: "🥒", answer: "cucumber", acceptedAnswers: ["cucumber"]),
    EndlessItem(
        emoji: "🌽", answer: "corn", acceptedAnswers: ["corn", "sweet corn"]),
    EndlessItem(
        emoji: "🍆",
        answer: "eggplant",
        acceptedAnswers: ["eggplant", "aubergine"]),
    EndlessItem(
        emoji: "🫑",
        answer: "bell pepper",
        acceptedAnswers: ["bell pepper", "pepper"]),
    EndlessItem(emoji: "🧄", answer: "garlic", acceptedAnswers: ["garlic"]),
    EndlessItem(emoji: "🧅", answer: "onion", acceptedAnswers: ["onion"]),
    EndlessItem(emoji: "🍄", answer: "mushroom", acceptedAnswers: ["mushroom"]),
    EndlessItem(
        emoji: "🫐",
        answer: "blueberry",
        acceptedAnswers: ["blueberry", "blueberries"]),
    EndlessItem(emoji: "🍑", answer: "peach", acceptedAnswers: ["peach"]),
    EndlessItem(emoji: "🍐", answer: "pear", acceptedAnswers: ["pear"]),
    EndlessItem(
        emoji: "🥝", answer: "kiwi", acceptedAnswers: ["kiwi", "kiwi fruit"]),
    EndlessItem(emoji: "🥥", answer: "coconut", acceptedAnswers: ["coconut"]),
    EndlessItem(
        emoji: "🥐", answer: "croissant", acceptedAnswers: ["croissant"]),
    EndlessItem(
        emoji: "🥞",
        answer: "pancake",
        acceptedAnswers: ["pancake", "pancakes"]),
    EndlessItem(
        emoji: "🧇", answer: "waffle", acceptedAnswers: ["waffle", "waffles"]),
    EndlessItem(emoji: "🥨", answer: "pretzel", acceptedAnswers: ["pretzel"]),
    EndlessItem(emoji: "🧀", answer: "cheese", acceptedAnswers: ["cheese"]),
    EndlessItem(emoji: "🍿", answer: "popcorn", acceptedAnswers: ["popcorn"]),
    EndlessItem(
        emoji: "🧤", answer: "glove", acceptedAnswers: ["glove", "gloves"]),
    EndlessItem(emoji: "🧣", answer: "scarf", acceptedAnswers: ["scarf"]),
    EndlessItem(
        emoji: "🧦", answer: "sock", acceptedAnswers: ["sock", "socks"]),
    EndlessItem(emoji: "🩳", answer: "shorts", acceptedAnswers: ["shorts"]),
    EndlessItem(emoji: "👖", answer: "jeans", acceptedAnswers: ["jeans"]),
    EndlessItem(
        emoji: "🧥", answer: "coat", acceptedAnswers: ["coat", "jacket"]),
    EndlessItem(
        emoji: "👔", answer: "tie", acceptedAnswers: ["tie", "necktie"]),
    EndlessItem(
        emoji: "🥾", answer: "boot", acceptedAnswers: ["boot", "boots"]),
    EndlessItem(
        emoji: "👠",
        answer: "high heel",
        acceptedAnswers: ["high heel", "high heels"]),
    EndlessItem(
        emoji: "🩴",
        answer: "flip-flop",
        acceptedAnswers: ["flip-flop", "flip-flops"]),
    EndlessItem(
        emoji: "🧢", answer: "cap", acceptedAnswers: ["cap", "baseball cap"]),
    EndlessItem(
        emoji: "🎒",
        answer: "backpack",
        acceptedAnswers: ["backpack", "rucksack"]),
    EndlessItem(
        emoji: "🧳",
        answer: "luggage",
        acceptedAnswers: ["luggage", "baggage", "suitcase"]),
    EndlessItem(emoji: "🥽", answer: "goggles", acceptedAnswers: ["goggles"]),
    EndlessItem(
        emoji: "👓",
        answer: "glasses",
        acceptedAnswers: ["glasses", "eyeglasses"]),
    EndlessItem(
        emoji: "🪥", answer: "toothbrush", acceptedAnswers: ["toothbrush"]),
    EndlessItem(emoji: "🧼", answer: "soap", acceptedAnswers: ["soap"]),
    EndlessItem(emoji: "🧽", answer: "sponge", acceptedAnswers: ["sponge"]),
    EndlessItem(emoji: "🧹", answer: "broom", acceptedAnswers: ["broom"]),
    EndlessItem(
        emoji: "🪣", answer: "bucket", acceptedAnswers: ["bucket", "pail"]),
    EndlessItem(emoji: "🧺", answer: "basket", acceptedAnswers: ["basket"]),
    EndlessItem(emoji: "🪑", answer: "chair", acceptedAnswers: ["chair"]),
    EndlessItem(
        emoji: "🛋️", answer: "sofa", acceptedAnswers: ["sofa", "couch"]),
    EndlessItem(emoji: "🪞", answer: "mirror", acceptedAnswers: ["mirror"]),
    EndlessItem(emoji: "🪟", answer: "window", acceptedAnswers: ["window"]),
    EndlessItem(
        emoji: "🪴",
        answer: "plant",
        acceptedAnswers: ["plant", "potted plant"]),
    EndlessItem(emoji: "🕯️", answer: "candle", acceptedAnswers: ["candle"]),
    EndlessItem(
        emoji: "🔦",
        answer: "flashlight",
        acceptedAnswers: ["flashlight", "torch"]),
    EndlessItem(emoji: "🪜", answer: "ladder", acceptedAnswers: ["ladder"]),
    EndlessItem(
        emoji: "🧰",
        answer: "toolbox",
        acceptedAnswers: ["toolbox", "tool box"]),
    EndlessItem(
        emoji: "🔧", answer: "wrench", acceptedAnswers: ["wrench", "spanner"]),
    EndlessItem(emoji: "🔨", answer: "hammer", acceptedAnswers: ["hammer"]),
    EndlessItem(
        emoji: "🪛", answer: "screwdriver", acceptedAnswers: ["screwdriver"]),
    EndlessItem(emoji: "🧲", answer: "magnet", acceptedAnswers: ["magnet"]),
    EndlessItem(
        emoji: "📎",
        answer: "paper clip",
        acceptedAnswers: ["paper clip", "paperclip"]),
    EndlessItem(emoji: "✂️", answer: "scissors", acceptedAnswers: ["scissors"]),
    EndlessItem(
        emoji: "📌", answer: "pin", acceptedAnswers: ["pin", "pushpin"]),
    EndlessItem(emoji: "📏", answer: "ruler", acceptedAnswers: ["ruler"]),
    EndlessItem(emoji: "🧮", answer: "abacus", acceptedAnswers: ["abacus"]),
    EndlessItem(
        emoji: "🔬", answer: "microscope", acceptedAnswers: ["microscope"]),
    EndlessItem(
        emoji: "🔭", answer: "telescope", acceptedAnswers: ["telescope"]),
    EndlessItem(
        emoji: "🩺", answer: "stethoscope", acceptedAnswers: ["stethoscope"]),
    EndlessItem(
        emoji: "💉",
        answer: "syringe",
        acceptedAnswers: ["syringe", "injection"]),
    EndlessItem(
        emoji: "🩹",
        answer: "bandage",
        acceptedAnswers: ["bandage", "plaster"]),
    EndlessItem(
        emoji: "🌡️", answer: "thermometer", acceptedAnswers: ["thermometer"]),
    EndlessItem(
        emoji: "🚑", answer: "ambulance", acceptedAnswers: ["ambulance"]),
    EndlessItem(
        emoji: "🚒",
        answer: "fire truck",
        acceptedAnswers: ["fire truck", "fire engine"]),
    EndlessItem(emoji: "🚜", answer: "tractor", acceptedAnswers: ["tractor"]),
    EndlessItem(
        emoji: "🛵",
        answer: "scooter",
        acceptedAnswers: ["scooter", "motor scooter"]),
    EndlessItem(
        emoji: "🛴",
        answer: "kick scooter",
        acceptedAnswers: ["kick scooter", "scooter"]),
    EndlessItem(
        emoji: "🚲", answer: "bicycle", acceptedAnswers: ["bicycle", "bike"]),
    EndlessItem(
        emoji: "🚁", answer: "helicopter", acceptedAnswers: ["helicopter"]),
    EndlessItem(
        emoji: "⛵",
        answer: "sailboat",
        acceptedAnswers: ["sailboat", "sailing boat"]),
    EndlessItem(
        emoji: "🚤",
        answer: "speedboat",
        acceptedAnswers: ["speedboat", "speed boat"]),
    EndlessItem(emoji: "⚓", answer: "anchor", acceptedAnswers: ["anchor"]),
    EndlessItem(
        emoji: "🚦",
        answer: "traffic light",
        acceptedAnswers: ["traffic light", "traffic lights"]),
    EndlessItem(emoji: "⛲", answer: "fountain", acceptedAnswers: ["fountain"]),
    EndlessItem(emoji: "🏟️", answer: "stadium", acceptedAnswers: ["stadium"]),
    EndlessItem(emoji: "🏭", answer: "factory", acceptedAnswers: ["factory"]),
    EndlessItem(emoji: "🏰", answer: "castle", acceptedAnswers: ["castle"]),
    EndlessItem(emoji: "🗼", answer: "tower", acceptedAnswers: ["tower"]),
    EndlessItem(emoji: "🌋", answer: "volcano", acceptedAnswers: ["volcano"]),
    EndlessItem(emoji: "🏝️", answer: "island", acceptedAnswers: ["island"]),
    EndlessItem(emoji: "🏜️", answer: "desert", acceptedAnswers: ["desert"]),
    EndlessItem(
        emoji: "🏕️",
        answer: "campsite",
        acceptedAnswers: ["campsite", "campground", "camp"]),
    EndlessItem(emoji: "🌈", answer: "rainbow", acceptedAnswers: ["rainbow"]),
    EndlessItem(
        emoji: "⚡", answer: "lightning", acceptedAnswers: ["lightning"]),
    EndlessItem(
        emoji: "❄️", answer: "snowflake", acceptedAnswers: ["snowflake"]),
    EndlessItem(
        emoji: "🌪️",
        answer: "tornado",
        acceptedAnswers: ["tornado", "twister"]),
    EndlessItem(emoji: "☂️", answer: "umbrella", acceptedAnswers: ["umbrella"]),
    EndlessItem(emoji: "🪁", answer: "kite", acceptedAnswers: ["kite"]),
    EndlessItem(
        emoji: "🎯", answer: "target", acceptedAnswers: ["target", "bullseye"]),
    EndlessItem(
        emoji: "🪀", answer: "yo-yo", acceptedAnswers: ["yo-yo", "yoyo"]),
    EndlessItem(
        emoji: "🧩",
        answer: "puzzle",
        acceptedAnswers: ["puzzle", "jigsaw puzzle"]),
    EndlessItem(emoji: "♟️", answer: "chess", acceptedAnswers: ["chess"]),
    EndlessItem(emoji: "🎳", answer: "bowling", acceptedAnswers: ["bowling"]),
    EndlessItem(emoji: "🏹", answer: "archery", acceptedAnswers: ["archery"]),
    EndlessItem(emoji: "🥊", answer: "boxing", acceptedAnswers: ["boxing"]),
    EndlessItem(
        emoji: "🤿",
        answer: "diving",
        acceptedAnswers: ["diving", "scuba diving"]),
    EndlessItem(emoji: "🎣", answer: "fishing", acceptedAnswers: ["fishing"]),
    EndlessItem(
        emoji: "⛷️", answer: "skiing", acceptedAnswers: ["skiing", "ski"]),
    EndlessItem(
        emoji: "🛹",
        answer: "skateboard",
        acceptedAnswers: ["skateboard", "skateboarding"]),
    EndlessItem(emoji: "🎻", answer: "violin", acceptedAnswers: ["violin"]),
    EndlessItem(
        emoji: "🎷",
        answer: "saxophone",
        acceptedAnswers: ["saxophone", "sax"]),
    EndlessItem(
        emoji: "🥁", answer: "drum", acceptedAnswers: ["drum", "drums"]),
    EndlessItem(emoji: "🎺", answer: "trumpet", acceptedAnswers: ["trumpet"]),
    EndlessItem(
        emoji: "🎧",
        answer: "headphones",
        acceptedAnswers: ["headphones", "headset"]),
    EndlessItem(emoji: "🔋", answer: "battery", acceptedAnswers: ["battery"]),
    EndlessItem(emoji: "🖨️", answer: "printer", acceptedAnswers: ["printer"]),
    EndlessItem(emoji: "⌨️", answer: "keyboard", acceptedAnswers: ["keyboard"]),
    EndlessItem(
        emoji: "🖱️",
        answer: "mouse",
        acceptedAnswers: ["mouse", "computer mouse"]),
    EndlessItem(
        emoji: "💡",
        answer: "light bulb",
        acceptedAnswers: ["light bulb", "lightbulb", "bulb"]),
    EndlessItem(emoji: "🔑", answer: "key", acceptedAnswers: ["key"]),
    EndlessItem(
        emoji: "🔒", answer: "lock", acceptedAnswers: ["lock", "padlock"]),
    EndlessItem(emoji: "🧾", answer: "receipt", acceptedAnswers: ["receipt"]),
    EndlessItem(
        emoji: "🛒",
        answer: "shopping cart",
        acceptedAnswers: ["shopping cart", "cart", "trolley"]),
    EndlessItem(
        emoji: "📦",
        answer: "package",
        acceptedAnswers: ["package", "parcel", "box"]),
    EndlessItem(
        emoji: "🧯",
        answer: "fire extinguisher",
        acceptedAnswers: ["fire extinguisher", "extinguisher"]),
    EndlessItem(
        emoji: "🪂", answer: "parachute", acceptedAnswers: ["parachute"]),
    EndlessItem(
        emoji: "🛟",
        answer: "life ring",
        acceptedAnswers: ["life ring", "lifebuoy", "life buoy"]),
    EndlessItem(emoji: "🧭", answer: "compass", acceptedAnswers: ["compass"]),
    EndlessItem(
        emoji: "⏳", answer: "hourglass", acceptedAnswers: ["hourglass"]),
    EndlessItem(
        emoji: "🧷", answer: "safety pin", acceptedAnswers: ["safety pin"]),
    EndlessItem(
        emoji: "🪤",
        answer: "mouse trap",
        acceptedAnswers: ["mouse trap", "mousetrap"]),
    EndlessItem(emoji: "🪠", answer: "plunger", acceptedAnswers: ["plunger"]),
    EndlessItem(emoji: "🧵", answer: "thread", acceptedAnswers: ["thread"]),
    EndlessItem(
        emoji: "🪡",
        answer: "needle",
        acceptedAnswers: ["needle", "sewing needle"]),
    EndlessItem(emoji: "🧶", answer: "yarn", acceptedAnswers: ["yarn", "wool"]),
    EndlessItem(emoji: "🪶", answer: "feather", acceptedAnswers: ["feather"]),
    EndlessItem(emoji: "🪵", answer: "wood", acceptedAnswers: ["wood", "log"]),
    EndlessItem(
        emoji: "🪨", answer: "rock", acceptedAnswers: ["rock", "stone"]),
    EndlessItem(
        emoji: "🪺", answer: "nest", acceptedAnswers: ["nest", "bird nest"]),
  ];

  static const expert = <EndlessItem>[
    EndlessItem(emoji: "🦝", answer: "raccoon", acceptedAnswers: ["raccoon"]),
    EndlessItem(emoji: "🦨", answer: "skunk", acceptedAnswers: ["skunk"]),
    EndlessItem(emoji: "🦡", answer: "badger", acceptedAnswers: ["badger"]),
    EndlessItem(emoji: "🦫", answer: "beaver", acceptedAnswers: ["beaver"]),
    EndlessItem(
        emoji: "🦬", answer: "bison", acceptedAnswers: ["bison", "buffalo"]),
    EndlessItem(emoji: "🦙", answer: "llama", acceptedAnswers: ["llama"]),
    EndlessItem(
        emoji: "🦧", answer: "orangutan", acceptedAnswers: ["orangutan"]),
    EndlessItem(emoji: "🦍", answer: "gorilla", acceptedAnswers: ["gorilla"]),
    EndlessItem(
        emoji: "🦏",
        answer: "rhinoceros",
        acceptedAnswers: ["rhinoceros", "rhino"]),
    EndlessItem(
        emoji: "🦛",
        answer: "hippopotamus",
        acceptedAnswers: ["hippopotamus", "hippo"]),
    EndlessItem(emoji: "🐆", answer: "leopard", acceptedAnswers: ["leopard"]),
    EndlessItem(
        emoji: "🐃",
        answer: "water buffalo",
        acceptedAnswers: ["water buffalo", "buffalo"]),
    EndlessItem(emoji: "🐂", answer: "ox", acceptedAnswers: ["ox", "bull"]),
    EndlessItem(emoji: "🫏", answer: "donkey", acceptedAnswers: ["donkey"]),
    EndlessItem(emoji: "🫎", answer: "moose", acceptedAnswers: ["moose"]),
    EndlessItem(emoji: "🦃", answer: "turkey", acceptedAnswers: ["turkey"]),
    EndlessItem(emoji: "🪿", answer: "goose", acceptedAnswers: ["goose"]),
    EndlessItem(emoji: "🦢", answer: "swan", acceptedAnswers: ["swan"]),
    EndlessItem(emoji: "🦅", answer: "eagle", acceptedAnswers: ["eagle"]),
    EndlessItem(
        emoji: "🐦‍⬛", answer: "crow", acceptedAnswers: ["crow", "raven"]),
    EndlessItem(emoji: "🦤", answer: "dodo", acceptedAnswers: ["dodo"]),
    EndlessItem(emoji: "🦆", answer: "duck", acceptedAnswers: ["duck"]),
    EndlessItem(emoji: "🐧", answer: "penguin", acceptedAnswers: ["penguin"]),
    EndlessItem(emoji: "🦭", answer: "seal", acceptedAnswers: ["seal"]),
    EndlessItem(emoji: "🐋", answer: "whale", acceptedAnswers: ["whale"]),
    EndlessItem(emoji: "🐬", answer: "dolphin", acceptedAnswers: ["dolphin"]),
    EndlessItem(
        emoji: "🪼", answer: "jellyfish", acceptedAnswers: ["jellyfish"]),
    EndlessItem(
        emoji: "🦐", answer: "shrimp", acceptedAnswers: ["shrimp", "prawn"]),
    EndlessItem(emoji: "🦪", answer: "oyster", acceptedAnswers: ["oyster"]),
    EndlessItem(
        emoji: "🐚",
        answer: "seashell",
        acceptedAnswers: ["seashell", "shell"]),
    EndlessItem(emoji: "🫚", answer: "ginger", acceptedAnswers: ["ginger"]),
    EndlessItem(emoji: "🫛", answer: "peas", acceptedAnswers: ["peas", "pea"]),
    EndlessItem(
        emoji: "🫘", answer: "beans", acceptedAnswers: ["beans", "bean"]),
    EndlessItem(emoji: "🌰", answer: "chestnut", acceptedAnswers: ["chestnut"]),
    EndlessItem(
        emoji: "🫒", answer: "olive", acceptedAnswers: ["olive", "olives"]),
    EndlessItem(
        emoji: "🍠", answer: "sweet potato", acceptedAnswers: ["sweet potato"]),
    EndlessItem(emoji: "🥔", answer: "potato", acceptedAnswers: ["potato"]),
    EndlessItem(emoji: "🥕", answer: "carrot", acceptedAnswers: ["carrot"]),
    EndlessItem(emoji: "🍋‍🟩", answer: "lime", acceptedAnswers: ["lime"]),
    EndlessItem(emoji: "🍈", answer: "melon", acceptedAnswers: ["melon"]),
    EndlessItem(
        emoji: "🍒", answer: "cherry", acceptedAnswers: ["cherry", "cherries"]),
    EndlessItem(
        emoji: "🍇", answer: "grapes", acceptedAnswers: ["grapes", "grape"]),
    EndlessItem(
        emoji: "🫓",
        answer: "flatbread",
        acceptedAnswers: ["flatbread", "flat bread"]),
    EndlessItem(emoji: "🥯", answer: "bagel", acceptedAnswers: ["bagel"]),
    EndlessItem(emoji: "🧆", answer: "falafel", acceptedAnswers: ["falafel"]),
    EndlessItem(
        emoji: "🥙", answer: "pita", acceptedAnswers: ["pita", "pita bread"]),
    EndlessItem(emoji: "🌯", answer: "burrito", acceptedAnswers: ["burrito"]),
    EndlessItem(emoji: "🫔", answer: "tamale", acceptedAnswers: ["tamale"]),
    EndlessItem(
        emoji: "🥟",
        answer: "dumpling",
        acceptedAnswers: ["dumpling", "dumplings"]),
    EndlessItem(
        emoji: "🦪",
        answer: "shellfish",
        acceptedAnswers: ["shellfish", "oyster"]),
    EndlessItem(
        emoji: "🥼",
        answer: "lab coat",
        acceptedAnswers: ["lab coat", "laboratory coat"]),
    EndlessItem(
        emoji: "🥻", answer: "sari", acceptedAnswers: ["sari", "saree"]),
    EndlessItem(emoji: "👘", answer: "kimono", acceptedAnswers: ["kimono"]),
    EndlessItem(
        emoji: "🩱",
        answer: "swimsuit",
        acceptedAnswers: ["swimsuit", "swimming suit"]),
    EndlessItem(
        emoji: "🩲",
        answer: "underwear",
        acceptedAnswers: ["underwear", "briefs"]),
    EndlessItem(
        emoji: "👞",
        answer: "dress shoe",
        acceptedAnswers: ["dress shoe", "shoe"]),
    EndlessItem(
        emoji: "🥿",
        answer: "flat shoe",
        acceptedAnswers: ["flat shoe", "flat"]),
    EndlessItem(
        emoji: "👒", answer: "sun hat", acceptedAnswers: ["sun hat", "hat"]),
    EndlessItem(emoji: "🎩", answer: "top hat", acceptedAnswers: ["top hat"]),
    EndlessItem(emoji: "🪖", answer: "helmet", acceptedAnswers: ["helmet"]),
    EndlessItem(emoji: "🪒", answer: "razor", acceptedAnswers: ["razor"]),
    EndlessItem(emoji: "🪮", answer: "comb", acceptedAnswers: ["comb"]),
    EndlessItem(
        emoji: "🧻",
        answer: "toilet paper",
        acceptedAnswers: ["toilet paper", "toilet roll"]),
    EndlessItem(
        emoji: "🪥", answer: "toothbrush", acceptedAnswers: ["toothbrush"]),
    EndlessItem(
        emoji: "🧴", answer: "lotion", acceptedAnswers: ["lotion", "bottle"]),
    EndlessItem(
        emoji: "🛁", answer: "bathtub", acceptedAnswers: ["bathtub", "bath"]),
    EndlessItem(emoji: "🚿", answer: "shower", acceptedAnswers: ["shower"]),
    EndlessItem(emoji: "🚽", answer: "toilet", acceptedAnswers: ["toilet"]),
    EndlessItem(emoji: "🪠", answer: "plunger", acceptedAnswers: ["plunger"]),
    EndlessItem(
        emoji: "🧷", answer: "safety pin", acceptedAnswers: ["safety pin"]),
    EndlessItem(
        emoji: "🗜️",
        answer: "clamp",
        acceptedAnswers: ["clamp", "vice", "vise"]),
    EndlessItem(
        emoji: "⛏️", answer: "pickaxe", acceptedAnswers: ["pickaxe", "pickax"]),
    EndlessItem(
        emoji: "🪚", answer: "saw", acceptedAnswers: ["saw", "hand saw"]),
    EndlessItem(emoji: "🪓", answer: "axe", acceptedAnswers: ["axe", "ax"]),
    EndlessItem(emoji: "⚙️", answer: "gear", acceptedAnswers: ["gear", "cog"]),
    EndlessItem(emoji: "⛓️", answer: "chain", acceptedAnswers: ["chain"]),
    EndlessItem(emoji: "🪝", answer: "hook", acceptedAnswers: ["hook"]),
    EndlessItem(emoji: "🧱", answer: "brick", acceptedAnswers: ["brick"]),
    EndlessItem(
        emoji: "🪧", answer: "sign", acceptedAnswers: ["sign", "signboard"]),
    EndlessItem(
        emoji: "🗑️",
        answer: "trash can",
        acceptedAnswers: ["trash can", "garbage can", "bin", "rubbish bin"]),
    EndlessItem(
        emoji: "🛻",
        answer: "pickup truck",
        acceptedAnswers: ["pickup truck", "pickup"]),
    EndlessItem(
        emoji: "🚚",
        answer: "delivery truck",
        acceptedAnswers: ["delivery truck", "truck", "lorry"]),
    EndlessItem(
        emoji: "🚛",
        answer: "semi truck",
        acceptedAnswers: ["semi truck", "truck", "lorry"]),
    EndlessItem(
        emoji: "🚋", answer: "tram", acceptedAnswers: ["tram", "streetcar"]),
    EndlessItem(emoji: "🚝", answer: "monorail", acceptedAnswers: ["monorail"]),
    EndlessItem(
        emoji: "🚠", answer: "cable car", acceptedAnswers: ["cable car"]),
    EndlessItem(
        emoji: "🚡",
        answer: "aerial tramway",
        acceptedAnswers: ["aerial tramway", "cable car", "gondola"]),
    EndlessItem(emoji: "🛶", answer: "canoe", acceptedAnswers: ["canoe"]),
    EndlessItem(
        emoji: "🛥️",
        answer: "motorboat",
        acceptedAnswers: ["motorboat", "motor boat"]),
    EndlessItem(
        emoji: "🛳️",
        answer: "cruise ship",
        acceptedAnswers: ["cruise ship", "ship"]),
    EndlessItem(
        emoji: "🗽",
        answer: "statue",
        acceptedAnswers: ["statue", "Statue of Liberty"]),
    EndlessItem(
        emoji: "🛕",
        answer: "temple",
        acceptedAnswers: ["temple", "Hindu temple"]),
    EndlessItem(emoji: "🕌", answer: "mosque", acceptedAnswers: ["mosque"]),
    EndlessItem(
        emoji: "🕍", answer: "synagogue", acceptedAnswers: ["synagogue"]),
    EndlessItem(
        emoji: "⛩️",
        answer: "shrine",
        acceptedAnswers: ["shrine", "Shinto shrine"]),
    EndlessItem(emoji: "🕋", answer: "Kaaba", acceptedAnswers: ["Kaaba"]),
    EndlessItem(emoji: "🛖", answer: "hut", acceptedAnswers: ["hut"]),
    EndlessItem(
        emoji: "🏚️",
        answer: "abandoned house",
        acceptedAnswers: ["abandoned house", "old house"]),
    EndlessItem(
        emoji: "🏗️",
        answer: "construction",
        acceptedAnswers: ["construction", "construction site"]),
    EndlessItem(
        emoji: "🛤️",
        answer: "railway track",
        acceptedAnswers: ["railway track", "railroad track", "train track"]),
    EndlessItem(
        emoji: "🌌",
        answer: "Milky Way",
        acceptedAnswers: ["Milky Way", "galaxy"]),
    EndlessItem(emoji: "☄️", answer: "comet", acceptedAnswers: ["comet"]),
    EndlessItem(
        emoji: "🪐", answer: "Saturn", acceptedAnswers: ["Saturn", "planet"]),
    EndlessItem(emoji: "🌑", answer: "new moon", acceptedAnswers: ["new moon"]),
    EndlessItem(
        emoji: "🌕", answer: "full moon", acceptedAnswers: ["full moon"]),
    EndlessItem(
        emoji: "🌊", answer: "wave", acceptedAnswers: ["wave", "ocean wave"]),
    EndlessItem(emoji: "🪸", answer: "coral", acceptedAnswers: ["coral"]),
    EndlessItem(
        emoji: "🪷",
        answer: "lotus",
        acceptedAnswers: ["lotus", "lotus flower"]),
    EndlessItem(emoji: "🌵", answer: "cactus", acceptedAnswers: ["cactus"]),
    EndlessItem(
        emoji: "🌾",
        answer: "rice",
        acceptedAnswers: ["rice", "rice plant", "grain"]),
    EndlessItem(
        emoji: "🎚️", answer: "slider", acceptedAnswers: ["slider", "control"]),
    EndlessItem(
        emoji: "🕹️", answer: "joystick", acceptedAnswers: ["joystick"]),
    EndlessItem(
        emoji: "🎛️",
        answer: "control knobs",
        acceptedAnswers: ["control knobs", "controls", "knobs"]),
    EndlessItem(
        emoji: "📡",
        answer: "satellite dish",
        acceptedAnswers: ["satellite dish", "dish"]),
    EndlessItem(
        emoji: "📠",
        answer: "fax machine",
        acceptedAnswers: ["fax machine", "fax"]),
    EndlessItem(emoji: "📟", answer: "pager", acceptedAnswers: ["pager"]),
    EndlessItem(
        emoji: "📽️",
        answer: "projector",
        acceptedAnswers: ["projector", "film projector"]),
    EndlessItem(
        emoji: "🎞️", answer: "film", acceptedAnswers: ["film", "film strip"]),
    EndlessItem(
        emoji: "💾",
        answer: "floppy disk",
        acceptedAnswers: ["floppy disk", "floppy"]),
    EndlessItem(
        emoji: "💿",
        answer: "CD",
        acceptedAnswers: ["CD", "compact disc", "disc"]),
    EndlessItem(emoji: "🪕", answer: "banjo", acceptedAnswers: ["banjo"]),
    EndlessItem(emoji: "🪈", answer: "flute", acceptedAnswers: ["flute"]),
    EndlessItem(emoji: "🪇", answer: "maracas", acceptedAnswers: ["maracas"]),
    EndlessItem(
        emoji: "🪘", answer: "drum", acceptedAnswers: ["drum", "long drum"]),
    EndlessItem(
        emoji: "🎼",
        answer: "sheet music",
        acceptedAnswers: ["sheet music", "music"]),
    EndlessItem(
        emoji: "🎬",
        answer: "clapperboard",
        acceptedAnswers: ["clapperboard", "clapper board"]),
    EndlessItem(
        emoji: "🎨",
        answer: "palette",
        acceptedAnswers: ["palette", "paint palette"]),
    EndlessItem(
        emoji: "🖌️",
        answer: "paintbrush",
        acceptedAnswers: ["paintbrush", "paint brush", "brush"]),
    EndlessItem(emoji: "🧵", answer: "thread", acceptedAnswers: ["thread"]),
    EndlessItem(emoji: "🧶", answer: "yarn", acceptedAnswers: ["yarn", "wool"]),
    EndlessItem(
        emoji: "🧪", answer: "test tube", acceptedAnswers: ["test tube"]),
    EndlessItem(
        emoji: "⚗️",
        answer: "flask",
        acceptedAnswers: ["flask", "laboratory flask"]),
    EndlessItem(
        emoji: "🧫", answer: "petri dish", acceptedAnswers: ["petri dish"]),
    EndlessItem(
        emoji: "🧬", answer: "DNA", acceptedAnswers: ["DNA", "double helix"]),
    EndlessItem(
        emoji: "🩻", answer: "X-ray", acceptedAnswers: ["X-ray", "xray"]),
    EndlessItem(
        emoji: "🦠",
        answer: "microbe",
        acceptedAnswers: ["microbe", "germ", "bacteria"]),
    EndlessItem(emoji: "🧠", answer: "brain", acceptedAnswers: ["brain"]),
    EndlessItem(
        emoji: "🫁", answer: "lungs", acceptedAnswers: ["lungs", "lung"]),
    EndlessItem(
        emoji: "🫀",
        answer: "heart",
        acceptedAnswers: ["heart", "anatomical heart"]),
    EndlessItem(emoji: "🦴", answer: "bone", acceptedAnswers: ["bone"]),
    EndlessItem(emoji: "🪬", answer: "amulet", acceptedAnswers: ["amulet"]),
    EndlessItem(
        emoji: "🧿",
        answer: "evil eye",
        acceptedAnswers: ["evil eye", "evil eye amulet"]),
    EndlessItem(
        emoji: "🪪",
        answer: "ID card",
        acceptedAnswers: ["ID card", "identity card", "identification card"]),
    EndlessItem(
        emoji: "🗳️", answer: "ballot box", acceptedAnswers: ["ballot box"]),
    EndlessItem(emoji: "🧾", answer: "receipt", acceptedAnswers: ["receipt"]),
    EndlessItem(
        emoji: "🗞️",
        answer: "newspaper",
        acceptedAnswers: ["newspaper", "rolled-up newspaper"]),
    EndlessItem(
        emoji: "🗂️",
        answer: "file folders",
        acceptedAnswers: ["file folders", "folders", "files"]),
    EndlessItem(
        emoji: "📇",
        answer: "card index",
        acceptedAnswers: ["card index", "index cards"]),
    EndlessItem(
        emoji: "🗃️",
        answer: "file box",
        acceptedAnswers: ["file box", "card file box"]),
    EndlessItem(
        emoji: "🗄️",
        answer: "filing cabinet",
        acceptedAnswers: ["filing cabinet", "file cabinet"]),
    EndlessItem(
        emoji: "🧨", answer: "firecracker", acceptedAnswers: ["firecracker"]),
    EndlessItem(
        emoji: "🪩",
        answer: "disco ball",
        acceptedAnswers: ["disco ball", "mirror ball"]),
    EndlessItem(
        emoji: "🪄",
        answer: "magic wand",
        acceptedAnswers: ["magic wand", "wand"]),
    EndlessItem(
        emoji: "🔮", answer: "crystal ball", acceptedAnswers: ["crystal ball"]),
    EndlessItem(
        emoji: "🧸",
        answer: "teddy bear",
        acceptedAnswers: ["teddy bear", "teddy"]),
    EndlessItem(
        emoji: "🪆",
        answer: "nesting doll",
        acceptedAnswers: ["nesting doll", "Russian doll"]),
    EndlessItem(
        emoji: "🪅", answer: "piñata", acceptedAnswers: ["piñata", "pinata"]),
    EndlessItem(
        emoji: "🪃", answer: "boomerang", acceptedAnswers: ["boomerang"]),
    EndlessItem(
        emoji: "🛷", answer: "sled", acceptedAnswers: ["sled", "sledge"]),
    EndlessItem(
        emoji: "🥌",
        answer: "curling",
        acceptedAnswers: ["curling", "curling stone"]),
  ];

  /// Union of **all** world-map stage packs (Learned deck for Endless).
  static List<EndlessItem> allLearnedPacks() {
    final byAnswer = <String, EndlessItem>{};
    for (final poolId in learnedPoolIds) {
      final pool = EmojiSpeakPools.poolFor(poolId);
      if (pool == null) continue;
      for (final item in pool) {
        final key = item.answer.trim().toLowerCase();
        if (key.isEmpty || unguessable.contains(key)) continue;
        byAnswer.putIfAbsent(
          key,
          () => EndlessItem(
            emoji: item.emoji,
            answer: item.answer,
            acceptedAnswers: [item.answer],
            meaningTh: item.meaningTh,
          ),
        );
      }
    }
    if (byAnswer.isEmpty) {
      final seed = EmojiSpeakPools.poolFor(seedLearnedPoolId) ?? const [];
      for (final item in seed) {
        byAnswer[item.answer.trim().toLowerCase()] = EndlessItem(
          emoji: item.emoji,
          answer: item.answer,
          acceptedAnswers: [item.answer],
          meaningTh: item.meaningTh,
        );
      }
    }
    return byAnswer.values.toList();
  }

  /// Deprecated alias — Learned is always all packs combined.
  static List<EndlessItem> learnedFromCompleted(Set<String> completedPoolIds) =>
      allLearnedPacks();

  static List<EndlessItem> deckForTier(
    EndlessPoolTier tier, {
    required List<EndlessItem> learned,
  }) {
    final raw = switch (tier) {
      EndlessPoolTier.starter => starter,
      EndlessPoolTier.learned => learned,
      EndlessPoolTier.challenge => challenge,
      EndlessPoolTier.expert => expert,
    };
    return [
      for (final item in raw)
        item.meaningTh.isNotEmpty
            ? item
            : item.withMeaning(
                EmojiSpeakEndlessMeanings.forAnswer(item.answer),
              ),
    ];
  }

  /// Pick next item for [score], avoiding [recentAnswers] until the deck cycles.
  /// Challenge/Expert prefer answers not already in [learned].
  static EndlessItem dealNext({
    required int score,
    required List<EndlessItem> learned,
    String? lastAnswer,
    Set<String> recentAnswers = const {},
    Random? random,
  }) {
    final rng = random ?? Random();
    final tiers = EmojiSpeakEndlessRules.tiersForScore(score);
    final learnedKeys = {
      for (final i in learned) i.answer.trim().toLowerCase(),
    };
    final recent = {
      for (final a in recentAnswers) a.trim().toLowerCase(),
    };
    if (lastAnswer != null) {
      recent.add(lastAnswer.trim().toLowerCase());
    }

    final order = List<EndlessPoolTier>.from(tiers)..shuffle(rng);
    for (final tier in order) {
      var deck = List<EndlessItem>.from(
        deckForTier(tier, learned: learned),
      );
      if (deck.isEmpty) continue;

      if ((tier == EndlessPoolTier.challenge || tier == EndlessPoolTier.expert) &&
          learnedKeys.isNotEmpty) {
        final filtered = deck
            .where((i) => !learnedKeys.contains(i.answer.trim().toLowerCase()))
            .toList();
        if (filtered.isNotEmpty) deck = filtered;
      }

      final unused = deck
          .where((i) => !recent.contains(i.answer.trim().toLowerCase()))
          .toList();
      if (unused.isNotEmpty) {
        return unused[rng.nextInt(unused.length)];
      }

      // Deck exhausted for this run — allow reshuffle but still avoid lastAnswer.
      if (lastAnswer != null && deck.length > 1) {
        final withoutLast = deck
            .where(
              (i) => i.answer.toLowerCase() != lastAnswer.toLowerCase(),
            )
            .toList();
        if (withoutLast.isNotEmpty) {
          return withoutLast[rng.nextInt(withoutLast.length)];
        }
      }
      return deck[rng.nextInt(deck.length)];
    }

    final fallback = learned.isNotEmpty ? learned : challenge;
    return fallback[rng.nextInt(fallback.length)];
  }

  /// Stage pool ids that feed Learned (all world-map playable packs).
  static List<String> get learnedPoolIds => [
        for (final stage in EmojiSpeakWorldMap.stages) stage.poolId,
      ];
}
