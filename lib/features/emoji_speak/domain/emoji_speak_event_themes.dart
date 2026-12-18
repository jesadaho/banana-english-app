import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'emoji_speak_endless_pools.dart';

/// Themed Emoji Speak Endless decks for events. An event turns one on with
/// its `topicId` (admin → Events), e.g. `christmas`. While it is on, the
/// first rounds and ~60% of later rounds come from the theme; the rest keep
/// the normal Endless decks so long runs still get harder.
/// Debug (Settings → debug): force an Endless theme without a live event,
/// e.g. `christmas`. In memory only; null = follow the active event.
final emojiSpeakDebugThemeProvider = StateProvider<String?>((ref) => null);

abstract final class EmojiSpeakEventThemes {
  static const christmasId = 'christmas';

  static const christmas = <EndlessItem>[
    EndlessItem(emoji: '🎄', answer: 'Christmas tree', acceptedAnswers: ['christmas tree', 'a christmas tree', 'tree'], meaningTh: 'ต้นคริสต์มาส'),
    EndlessItem(emoji: '🎅', answer: 'Santa', acceptedAnswers: ['santa', 'santa claus', 'father christmas'], meaningTh: 'ซานตาคลอส'),
    EndlessItem(emoji: '⛄', answer: 'snowman', acceptedAnswers: ['snowman', 'a snowman', 'snow man'], meaningTh: 'ตุ๊กตาหิมะ'),
    EndlessItem(emoji: '❄️', answer: 'snow', acceptedAnswers: ['snow', 'snowflake', 'a snowflake'], meaningTh: 'หิมะ'),
    EndlessItem(emoji: '🦌', answer: 'reindeer', acceptedAnswers: ['reindeer', 'a reindeer', 'deer'], meaningTh: 'กวางเรนเดียร์'),
    EndlessItem(emoji: '🎁', answer: 'gift', acceptedAnswers: ['gift', 'a gift', 'present', 'a present'], meaningTh: 'ของขวัญ'),
    EndlessItem(emoji: '🔔', answer: 'bell', acceptedAnswers: ['bell', 'a bell', 'bells'], meaningTh: 'กระดิ่ง'),
    EndlessItem(emoji: '🧦', answer: 'socks', acceptedAnswers: ['socks', 'sock', 'stocking', 'stockings'], meaningTh: 'ถุงเท้า'),
    EndlessItem(emoji: '🍪', answer: 'cookie', acceptedAnswers: ['cookie', 'cookies', 'a cookie', 'biscuit'], meaningTh: 'คุกกี้'),
    EndlessItem(emoji: '🕯️', answer: 'candle', acceptedAnswers: ['candle', 'a candle', 'candles'], meaningTh: 'เทียน'),
    EndlessItem(emoji: '⭐', answer: 'star', acceptedAnswers: ['star', 'a star', 'stars'], meaningTh: 'ดาว'),
    EndlessItem(emoji: '🧣', answer: 'scarf', acceptedAnswers: ['scarf', 'a scarf'], meaningTh: 'ผ้าพันคอ'),
    EndlessItem(emoji: '🧤', answer: 'gloves', acceptedAnswers: ['gloves', 'glove', 'mittens'], meaningTh: 'ถุงมือ'),
    EndlessItem(emoji: '🎂', answer: 'cake', acceptedAnswers: ['cake', 'a cake'], meaningTh: 'เค้ก'),
    EndlessItem(emoji: '🛷', answer: 'sled', acceptedAnswers: ['sled', 'sleigh', 'sledge', 'a sled', 'a sleigh'], meaningTh: 'เลื่อนหิมะ'),
    EndlessItem(emoji: '👼', answer: 'angel', acceptedAnswers: ['angel', 'an angel'], meaningTh: 'นางฟ้า'),
    EndlessItem(emoji: '🎶', answer: 'music', acceptedAnswers: ['music', 'song', 'songs'], meaningTh: 'เพลง'),
    EndlessItem(emoji: '🌲', answer: 'pine tree', acceptedAnswers: ['pine tree', 'tree', 'pine'], meaningTh: 'ต้นสน'),
    EndlessItem(emoji: '🍫', answer: 'chocolate', acceptedAnswers: ['chocolate'], meaningTh: 'ช็อกโกแลต'),
    EndlessItem(emoji: '🍬', answer: 'candy', acceptedAnswers: ['candy', 'sweet', 'sweets'], meaningTh: 'ลูกอม'),
    EndlessItem(emoji: '🎀', answer: 'ribbon', acceptedAnswers: ['ribbon', 'bow', 'a ribbon'], meaningTh: 'ริบบิ้น'),
    EndlessItem(emoji: '🎈', answer: 'balloon', acceptedAnswers: ['balloon', 'balloons', 'a balloon'], meaningTh: 'ลูกโป่ง'),
    EndlessItem(emoji: '⛸️', answer: 'ice skating', acceptedAnswers: ['ice skating', 'skating', 'ice skate', 'skate'], meaningTh: 'สเก็ตน้ำแข็ง'),
    EndlessItem(emoji: '🏔️', answer: 'mountain', acceptedAnswers: ['mountain', 'snow mountain', 'mountains'], meaningTh: 'ภูเขา'),
    EndlessItem(emoji: '🥶', answer: 'cold', acceptedAnswers: ['cold', 'freezing', "i'm cold", 'i am cold'], meaningTh: 'หนาว'),
    EndlessItem(emoji: '🎉', answer: 'party', acceptedAnswers: ['party', 'celebration', 'celebrate'], meaningTh: 'ปาร์ตี้'),
    EndlessItem(emoji: '🎆', answer: 'fireworks', acceptedAnswers: ['fireworks', 'firework', 'happy new year'], meaningTh: 'ดอกไม้ไฟ'),
    EndlessItem(emoji: '🥂', answer: 'cheers', acceptedAnswers: ['cheers', 'toast'], meaningTh: 'ชนแก้ว'),
    // Christmas (more)
    EndlessItem(emoji: '🧝', answer: 'elf', acceptedAnswers: ['elf', 'an elf', 'elves'], meaningTh: 'เอลฟ์ (ผู้ช่วยซานต้า)'),
    EndlessItem(emoji: '🤶', answer: 'Mrs. Claus', acceptedAnswers: ['mrs claus', 'mrs. claus', 'mother christmas', 'mrs santa', 'santa'], meaningTh: 'คุณนายซานต้า'),
    EndlessItem(emoji: '🦃', answer: 'turkey', acceptedAnswers: ['turkey', 'a turkey'], meaningTh: 'ไก่งวง'),
    EndlessItem(emoji: '🧸', answer: 'teddy bear', acceptedAnswers: ['teddy bear', 'teddy', 'bear', 'a teddy bear'], meaningTh: 'ตุ๊กตาหมี'),
    EndlessItem(emoji: '💌', answer: 'card', acceptedAnswers: ['card', 'christmas card', 'letter', 'love letter', 'a card'], meaningTh: 'การ์ด'),
    EndlessItem(emoji: '🎵', answer: 'song', acceptedAnswers: ['song', 'carol', 'christmas carol', 'music', 'music note'], meaningTh: 'เพลง'),
    EndlessItem(emoji: '🍗', answer: 'chicken', acceptedAnswers: ['chicken', 'chicken leg', 'drumstick', 'fried chicken', 'meat'], meaningTh: 'ไก่'),
    EndlessItem(emoji: '🥧', answer: 'pie', acceptedAnswers: ['pie', 'a pie', 'apple pie'], meaningTh: 'พาย'),
    EndlessItem(emoji: '🧁', answer: 'cupcake', acceptedAnswers: ['cupcake', 'a cupcake', 'cake', 'muffin'], meaningTh: 'คัพเค้ก'),
    EndlessItem(emoji: '🥛', answer: 'milk', acceptedAnswers: ['milk', 'a glass of milk'], meaningTh: 'นม'),
    EndlessItem(emoji: '🥕', answer: 'carrot', acceptedAnswers: ['carrot', 'a carrot', 'carrots'], meaningTh: 'แครอท'),
    EndlessItem(emoji: '🏡', answer: 'home', acceptedAnswers: ['home', 'house', 'a house'], meaningTh: 'บ้าน'),
    EndlessItem(emoji: '🛍️', answer: 'shopping', acceptedAnswers: ['shopping', 'shopping bag', 'shopping bags', 'bags'], meaningTh: 'ช้อปปิ้ง'),
    EndlessItem(emoji: '🚂', answer: 'train', acceptedAnswers: ['train', 'a train', 'toy train'], meaningTh: 'รถไฟ'),
    EndlessItem(emoji: '🤖', answer: 'robot', acceptedAnswers: ['robot', 'a robot', 'toy robot'], meaningTh: 'หุ่นยนต์'),
    EndlessItem(emoji: '🥁', answer: 'drum', acceptedAnswers: ['drum', 'a drum', 'drums'], meaningTh: 'กลอง'),
    EndlessItem(emoji: '🎹', answer: 'piano', acceptedAnswers: ['piano', 'keyboard', 'a piano'], meaningTh: 'เปียโน'),
    EndlessItem(emoji: '⛪', answer: 'church', acceptedAnswers: ['church', 'a church'], meaningTh: 'โบสถ์'),
    EndlessItem(emoji: '💡', answer: 'light', acceptedAnswers: ['light', 'lights', 'light bulb', 'bulb', 'idea'], meaningTh: 'ไฟ / หลอดไฟ'),
    EndlessItem(emoji: '🍭', answer: 'lollipop', acceptedAnswers: ['lollipop', 'a lollipop', 'candy'], meaningTh: 'อมยิ้ม'),
    EndlessItem(emoji: '📦', answer: 'box', acceptedAnswers: ['box', 'a box', 'package', 'parcel'], meaningTh: 'กล่อง'),
    EndlessItem(emoji: '🌃', answer: 'night', acceptedAnswers: ['night', 'at night', 'city night', 'silent night'], meaningTh: 'กลางคืน'),
    EndlessItem(emoji: '😴', answer: 'sleep', acceptedAnswers: ['sleep', 'sleeping', 'sleepy', 'tired'], meaningTh: 'นอนหลับ'),
    EndlessItem(emoji: '🎺', answer: 'trumpet', acceptedAnswers: ['trumpet', 'a trumpet'], meaningTh: 'ทรัมเป็ต'),
    // Winter
    EndlessItem(emoji: '🧥', answer: 'coat', acceptedAnswers: ['coat', 'a coat', 'jacket', 'a jacket'], meaningTh: 'เสื้อโค้ท'),
    EndlessItem(emoji: '👢', answer: 'boots', acceptedAnswers: ['boots', 'boot'], meaningTh: 'รองเท้าบูท'),
    EndlessItem(emoji: '🐧', answer: 'penguin', acceptedAnswers: ['penguin', 'a penguin', 'penguins'], meaningTh: 'เพนกวิน'),
    EndlessItem(emoji: '🐻‍❄️', answer: 'polar bear', acceptedAnswers: ['polar bear', 'a polar bear', 'white bear', 'bear'], meaningTh: 'หมีขั้วโลก'),
    EndlessItem(emoji: '☕', answer: 'hot chocolate', acceptedAnswers: ['hot chocolate', 'cocoa', 'coffee', 'hot drink', 'tea'], meaningTh: 'โกโก้ร้อน'),
    EndlessItem(emoji: '🔥', answer: 'fire', acceptedAnswers: ['fire', 'fireplace', 'hot'], meaningTh: 'ไฟ / เตาผิง'),
    EndlessItem(emoji: '⛷️', answer: 'ski', acceptedAnswers: ['ski', 'skiing', 'skier'], meaningTh: 'สกี'),
    EndlessItem(emoji: '🧊', answer: 'ice', acceptedAnswers: ['ice', 'ice cube', 'ice cubes'], meaningTh: 'น้ำแข็ง'),
    EndlessItem(emoji: '🌨️', answer: 'snowing', acceptedAnswers: ['snowing', 'snow', 'it is snowing', 'it\'s snowing', 'snowy'], meaningTh: 'หิมะตก'),
    EndlessItem(emoji: '🌬️', answer: 'wind', acceptedAnswers: ['wind', 'windy', 'blow', 'cold wind'], meaningTh: 'ลม'),
    EndlessItem(emoji: '🧢', answer: 'cap', acceptedAnswers: ['cap', 'hat', 'a cap', 'a hat'], meaningTh: 'หมวก'),
    EndlessItem(emoji: '🍲', answer: 'soup', acceptedAnswers: ['soup', 'hot pot', 'stew', 'hot soup'], meaningTh: 'ซุป'),
    EndlessItem(emoji: '🍵', answer: 'tea', acceptedAnswers: ['tea', 'green tea', 'hot tea'], meaningTh: 'ชา'),
    EndlessItem(emoji: '🧶', answer: 'wool', acceptedAnswers: ['wool', 'yarn', 'knit', 'knitting'], meaningTh: 'ไหมพรม'),
    EndlessItem(emoji: '🏂', answer: 'snowboard', acceptedAnswers: ['snowboard', 'snowboarding', 'snowboarder'], meaningTh: 'สโนว์บอร์ด'),
    EndlessItem(emoji: '🦊', answer: 'fox', acceptedAnswers: ['fox', 'a fox'], meaningTh: 'สุนัขจิ้งจอก'),
    EndlessItem(emoji: '🦉', answer: 'owl', acceptedAnswers: ['owl', 'an owl'], meaningTh: 'นกฮูก'),
    EndlessItem(emoji: '🤧', answer: 'sneeze', acceptedAnswers: ['sneeze', 'sneezing', 'cold', 'a cold', 'flu', 'sick'], meaningTh: 'จาม / เป็นหวัด'),
    EndlessItem(emoji: '🌡️', answer: 'thermometer', acceptedAnswers: ['thermometer', 'temperature', 'fever'], meaningTh: 'เทอร์โมมิเตอร์'),
    EndlessItem(emoji: '🍜', answer: 'noodles', acceptedAnswers: ['noodles', 'noodle', 'ramen', 'noodle soup'], meaningTh: 'ก๋วยเตี๋ยว'),
    EndlessItem(emoji: '🍠', answer: 'sweet potato', acceptedAnswers: ['sweet potato', 'potato', 'sweet potatoes'], meaningTh: 'มันเผา'),
    EndlessItem(emoji: '⛺', answer: 'tent', acceptedAnswers: ['tent', 'camping', 'camp', 'a tent'], meaningTh: 'เต็นท์'),
    EndlessItem(emoji: '🍓', answer: 'strawberry', acceptedAnswers: ['strawberry', 'strawberries', 'a strawberry'], meaningTh: 'สตรอว์เบอร์รี'),
    // New Year
    EndlessItem(emoji: '🎊', answer: 'confetti', acceptedAnswers: ['confetti', 'party', 'celebrate', 'celebration'], meaningTh: 'กระดาษโปรย'),
    EndlessItem(emoji: '🕛', answer: 'midnight', acceptedAnswers: ['midnight', 'twelve o\'clock', 'twelve', '12', '12 o\'clock'], meaningTh: 'เที่ยงคืน'),
    EndlessItem(emoji: '📅', answer: 'calendar', acceptedAnswers: ['calendar', 'new year', 'date'], meaningTh: 'ปฏิทิน'),
    EndlessItem(emoji: '🙏', answer: 'wish', acceptedAnswers: ['wish', 'make a wish', 'pray', 'please', 'thank you'], meaningTh: 'อธิษฐาน / ขอพร'),
    EndlessItem(emoji: '👨‍👩‍👧', answer: 'family', acceptedAnswers: ['family', 'my family'], meaningTh: 'ครอบครัว'),
    EndlessItem(emoji: '🤗', answer: 'hug', acceptedAnswers: ['hug', 'a hug', 'hugs'], meaningTh: 'กอด'),
    EndlessItem(emoji: '⏰', answer: 'clock', acceptedAnswers: ['clock', 'alarm clock', 'alarm', 'time'], meaningTh: 'นาฬิกา'),
    EndlessItem(emoji: '🎇', answer: 'sparkler', acceptedAnswers: ['sparkler', 'sparklers', 'fireworks', 'firework'], meaningTh: 'พลุ / ไฟเย็น'),
    EndlessItem(emoji: '💃', answer: 'dance', acceptedAnswers: ['dance', 'dancing', 'dancer'], meaningTh: 'เต้น'),
    EndlessItem(emoji: '🎤', answer: 'sing', acceptedAnswers: ['sing', 'singing', 'karaoke', 'microphone', 'mic'], meaningTh: 'ร้องเพลง'),
    EndlessItem(emoji: '📸', answer: 'photo', acceptedAnswers: ['photo', 'camera', 'picture', 'take a photo', 'selfie'], meaningTh: 'รูปถ่าย'),
    EndlessItem(emoji: '✈️', answer: 'travel', acceptedAnswers: ['travel', 'airplane', 'plane', 'trip', 'fly'], meaningTh: 'เดินทาง'),
    EndlessItem(emoji: '🛕', answer: 'temple', acceptedAnswers: ['temple', 'a temple'], meaningTh: 'วัด'),
    EndlessItem(emoji: '🎯', answer: 'goal', acceptedAnswers: ['goal', 'target', 'dart', 'bullseye'], meaningTh: 'เป้าหมาย'),
    EndlessItem(emoji: '💪', answer: 'strong', acceptedAnswers: ['strong', 'muscle', 'muscles', 'exercise'], meaningTh: 'แข็งแรง'),
    EndlessItem(emoji: '🏃', answer: 'run', acceptedAnswers: ['run', 'running', 'runner', 'jog', 'jogging'], meaningTh: 'วิ่ง'),
    EndlessItem(emoji: '📖', answer: 'book', acceptedAnswers: ['book', 'a book', 'read', 'reading'], meaningTh: 'หนังสือ'),
    EndlessItem(emoji: '🍀', answer: 'lucky', acceptedAnswers: ['lucky', 'luck', 'good luck', 'clover', 'four leaf clover'], meaningTh: 'โชคดี'),
    EndlessItem(emoji: '🌅', answer: 'sunrise', acceptedAnswers: ['sunrise', 'sunset', 'morning', 'sun'], meaningTh: 'พระอาทิตย์ขึ้น'),
    EndlessItem(emoji: '🥳', answer: 'happy', acceptedAnswers: ['happy', 'party', 'celebrate', 'happy new year'], meaningTh: 'มีความสุข'),
    EndlessItem(emoji: '🧑‍🤝‍🧑', answer: 'friends', acceptedAnswers: ['friends', 'friend', 'best friends'], meaningTh: 'เพื่อน'),
  ];

  /// Deck for an event `topicId`, or null when it has no theme.
  static List<EndlessItem>? deckFor(String? topicId) => switch (topicId) {
        christmasId => christmas,
        _ => null,
      };

  /// Small label on the play screen (`🎄 Christmas`).
  static String? labelFor(String? topicId, {required bool english}) =>
      switch (topicId) {
        christmasId => english ? '🎄 Christmas Edition' : '🎄 ฉบับคริสต์มาส',
        _ => null,
      };

  /// Rounds before [score] this many always use the theme.
  static const themedOpeningRounds = 5;
  static const themedShare = 0.6;

  /// Themed pick (avoids [recent]); null = use the normal Endless deal.
  static EndlessItem? pick({
    required List<EndlessItem> deck,
    required int score,
    required Set<String> recent,
    Random? random,
  }) {
    final rng = random ?? Random();
    if (score >= themedOpeningRounds && rng.nextDouble() >= themedShare) {
      return null;
    }
    final unused = deck
        .where((i) => !recent.contains(i.answer.trim().toLowerCase()))
        .toList();
    if (unused.isEmpty) return null;
    return unused[rng.nextInt(unused.length)];
  }
}
