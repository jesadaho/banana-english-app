import 'dart:math';

import 'say_it_item.dart';
import 'say_it_topics.dart';

/// Phrase pools keyed by [SayItTopic.id].
abstract final class SayItPools {
  static const dealCount = 7;
  static const foundationDealCount = 5;

  static int dealCountFor(String topicId) {
    if (topicId == 'fnd_v7_u14n04') return 6;
    return SayItTopics.isFoundationTopic(topicId)
        ? foundationDealCount
        : dealCount;
  }

  static List<SayItItem>? poolFor(String topicId) => _byTopicId[topicId];

  static int poolSize(String topicId) => poolFor(topicId)?.length ?? 0;

  /// Shuffle and take [dealCount] items (or all if pool is smaller).
  static List<SayItItem> deal(String topicId, {Random? random}) {
    final pool = List<SayItItem>.from(poolFor(topicId) ?? const []);
    if (pool.isEmpty) return const [];
    final rng = random ?? Random();
    pool.shuffle(rng);
    final n = dealCount.clamp(0, pool.length);
    return pool.take(n).toList(growable: false);
  }

  static const _byTopicId = <String, List<SayItItem>>{
    'directions': _directions,
    'time_expressions': _timeExpressions,
    'where': _where,
    'every_any': _everyAny,
    'reactions_expressions': _reactionsExpressions,
    'thats': _thats,
    'fnd_v2_first_conversation': _firstConversation,
    'fnd_v2_be_polite': _bePolite,
    'fnd_v2_survival': _survival,
    'fnd_v2_daily_time': _dailyTime,
    'fnd_v2_people_family': _peopleFamily,
    'fnd_v2_numbers_shopping': _numbersShopping,
    'fnd_v2_about_me': _aboutMe,
    'fnd_v2_ask_me': _askMe,
  };

  static const _directions = <SayItItem>[
    SayItItem(
      id: 'go_straight',
      promptTh: 'ตรงไป',
      answerEn: 'go straight',
      acceptedAnswers: [
        'go straight ahead',
        'straight ahead',
        'go straight on'
      ],
    ),
    SayItItem(
      id: 'turn_left',
      promptTh: 'เลี้ยวซ้าย',
      answerEn: 'turn left',
      acceptedAnswers: ['turn to the left'],
    ),
    SayItItem(
      id: 'turn_right',
      promptTh: 'เลี้ยวขวา',
      answerEn: 'turn right',
      acceptedAnswers: ['turn to the right'],
    ),
    SayItItem(
      id: 'make_a_u_turn',
      promptTh: 'ยูเทิร์น / กลับรถ',
      answerEn: 'make a U-turn',
      acceptedAnswers: [
        'make a u turn',
        'do a U-turn',
        'do a u turn',
        'U-turn',
        'u turn'
      ],
    ),
    SayItItem(
      id: 'go_back',
      promptTh: 'ย้อนกลับไป',
      answerEn: 'go back',
      acceptedAnswers: ['turn back', 'go back the way you came'],
    ),
    SayItItem(
      id: 'keep_going',
      promptTh: 'ตรงไปเรื่อย ๆ',
      answerEn: 'keep going',
      acceptedAnswers: [
        'keep going straight',
        'keep straight on',
        'keep going straight ahead'
      ],
    ),
    SayItItem(
      id: 'on_the_left',
      promptTh: 'อยู่ทางซ้าย',
      answerEn: 'it\'s on the left',
      acceptedAnswers: [
        'it is on the left',
        'on the left',
        'on your left',
        'it\'s on your left'
      ],
    ),
    SayItItem(
      id: 'on_the_right',
      promptTh: 'อยู่ทางขวา',
      answerEn: 'it\'s on the right',
      acceptedAnswers: [
        'it is on the right',
        'on the right',
        'on your right',
        'it\'s on your right'
      ],
    ),
    SayItItem(
      id: 'first_left',
      promptTh: 'เลี้ยวซ้ายแยกแรก',
      answerEn: 'take the first left',
      acceptedAnswers: [
        'take the first turn on the left',
        'first left',
        'take the first left turn'
      ],
    ),
    SayItItem(
      id: 'second_right',
      promptTh: 'เลี้ยวขวาแยกที่สอง',
      answerEn: 'take the second right',
      acceptedAnswers: [
        'take the second turn on the right',
        'second right',
        'take the second right turn'
      ],
    ),
    SayItItem(
      id: 'at_the_corner',
      promptTh: 'ตรงหัวมุม',
      answerEn: 'at the corner',
      acceptedAnswers: ['on the corner'],
    ),
    SayItItem(
      id: 'at_the_traffic_lights',
      promptTh: 'ตรงไฟแดง',
      answerEn: 'at the traffic lights',
      acceptedAnswers: [
        'at the traffic light',
        'at the lights',
        'at the light'
      ],
    ),
    SayItItem(
      id: 'at_the_intersection',
      promptTh: 'ตรงสี่แยก',
      answerEn: 'at the intersection',
      acceptedAnswers: ['at the crossroads', 'at the junction'],
    ),
    SayItItem(
      id: 'go_past_the_bank',
      promptTh: 'เลยธนาคารไป',
      answerEn: 'go past the bank',
      acceptedAnswers: ['walk past the bank', 'drive past the bank'],
    ),
    SayItItem(
      id: 'cross_the_road',
      promptTh: 'ข้ามถนน',
      answerEn: 'cross the road',
      acceptedAnswers: ['cross the street'],
    ),
    SayItItem(
      id: 'next_to_the_bank',
      promptTh: 'อยู่ติดกับธนาคาร',
      answerEn: 'it\'s next to the bank',
      acceptedAnswers: ['it is next to the bank', 'next to the bank'],
    ),
    SayItItem(
      id: 'opposite_the_school',
      promptTh: 'อยู่ตรงข้ามโรงเรียน',
      answerEn: 'it\'s opposite the school',
      acceptedAnswers: [
        'it is opposite the school',
        'opposite the school',
        'it\'s across from the school',
        'across from the school'
      ],
    ),
    SayItItem(
      id: 'stop_here',
      promptTh: 'จอดตรงนี้',
      answerEn: 'stop here',
      acceptedAnswers: ['stop here please', 'please stop here'],
    ),
    SayItItem(
      id: 'pull_over',
      promptTh: 'จอดข้างทางหน่อย',
      answerEn: 'pull over',
      acceptedAnswers: [
        'pull over here',
        'please pull over',
        'pull over please'
      ],
    ),
    SayItItem(
      id: 'how_do_i_get_to',
      promptTh: 'ไปสถานีรถไฟยังไงครับ',
      answerEn: 'How do I get to the station?',
      acceptedAnswers: [
        'how do i get to the train station',
        'how can i get to the station',
        'how do i go to the station'
      ],
    ),
  ];

  static const _timeExpressions = <SayItItem>[
    SayItItem(
      id: 'all_the_time',
      promptTh: 'ตลอดเวลา',
      answerEn: 'all the time',
    ),
    SayItItem(
      id: 'every_time',
      promptTh: 'ทุกครั้ง',
      answerEn: 'every time',
    ),
    SayItItem(
      id: 'on_time',
      promptTh: 'ตรงเวลา',
      answerEn: 'on time',
    ),
    SayItItem(
      id: 'in_time',
      promptTh: 'ทันเวลา',
      answerEn: 'in time',
    ),
    SayItItem(
      id: 'sometimes',
      promptTh: 'บางครั้ง',
      answerEn: 'sometimes',
      acceptedAnswers: ['at times'],
    ),
    SayItItem(
      id: 'first_time',
      promptTh: 'เป็นครั้งแรก',
      answerEn: 'first time',
      acceptedAnswers: ['the first time'],
    ),
    SayItItem(
      id: 'next_time',
      promptTh: 'ครั้งหน้า',
      answerEn: 'next time',
    ),
    SayItItem(
      id: 'last_time',
      promptTh: 'ครั้งที่แล้ว',
      answerEn: 'last time',
    ),
    SayItItem(
      id: 'from_time_to_time',
      promptTh: 'เป็นครั้งคราว',
      answerEn: 'from time to time',
    ),
    SayItItem(
      id: 'at_the_same_time',
      promptTh: 'ในเวลาเดียวกัน',
      answerEn: 'at the same time',
    ),
    SayItItem(
      id: 'for_the_time_being',
      promptTh: 'ชั่วคราว',
      answerEn: 'for the time being',
    ),
    SayItItem(
      id: 'over_time',
      promptTh: 'เมื่อเวลาผ่านไป',
      answerEn: 'over time',
    ),
    SayItItem(
      id: 'take_time',
      promptTh: 'ใช้เวลา',
      answerEn: 'take time',
    ),
    SayItItem(
      id: 'waste_time',
      promptTh: 'เสียเวลา',
      answerEn: 'waste time',
    ),
    SayItItem(
      id: 'save_time',
      promptTh: 'ประหยัดเวลา',
      answerEn: 'save time',
    ),
    SayItItem(
      id: 'make_time',
      promptTh: 'หาเวลา',
      answerEn: 'make time',
    ),
    SayItItem(
      id: 'kill_time',
      promptTh: 'ฆ่าเวลา',
      answerEn: 'kill time',
    ),
    SayItItem(
      id: 'times_up',
      promptTh: 'หมดเวลา',
      answerEn: "time's up",
      acceptedAnswers: ['times up', 'run out of time', 'out of time'],
    ),
    SayItItem(
      id: 'have_a_good_time',
      promptTh: 'มีช่วงเวลาที่ดี',
      answerEn: 'have a good time',
    ),
    SayItItem(
      id: 'once_upon_a_time',
      promptTh: 'กาลครั้งหนึ่ง',
      answerEn: 'once upon a time',
    ),
  ];

  static const _where = <SayItItem>[
    SayItItem(
      id: 'where_are_you',
      promptTh: 'อยู่ไหน?',
      answerEn: 'where are you?',
    ),
    SayItItem(
      id: 'where_are_you_going',
      promptTh: 'กำลังไปไหน?',
      answerEn: 'where are you going?',
    ),
    SayItItem(
      id: 'where_are_you_from',
      promptTh: 'คุณมาจากไหน?',
      answerEn: 'where are you from?',
    ),
    SayItItem(
      id: 'where_do_you_live',
      promptTh: 'คุณอยู่ที่ไหน?',
      answerEn: 'where do you live?',
    ),
    SayItItem(
      id: 'where_do_you_work',
      promptTh: 'คุณทำงานที่ไหน?',
      answerEn: 'where do you work?',
    ),
    SayItItem(
      id: 'where_do_you_study',
      promptTh: 'คุณเรียนที่ไหน?',
      answerEn: 'where do you study?',
    ),
    SayItItem(
      id: 'where_will_you_go',
      promptTh: 'คุณจะไปไหน?',
      answerEn: 'where will you go?',
    ),
    SayItItem(
      id: 'where_are_we_going',
      promptTh: 'เราจะไปไหนกัน?',
      answerEn: 'where are we going?',
    ),
    SayItItem(
      id: 'where_should_we_meet',
      promptTh: 'เราจะเจอกันที่ไหน?',
      answerEn: 'where should we meet?',
    ),
    SayItItem(
      id: 'where_do_you_want_to_go',
      promptTh: 'คุณอยากไปที่ไหน?',
      answerEn: 'where do you want to go?',
    ),
    SayItItem(
      id: 'where_do_you_want_to_eat',
      promptTh: 'คุณอยากกินที่ไหน?',
      answerEn: 'where do you want to eat?',
    ),
    SayItItem(
      id: 'where_did_you_buy_this',
      promptTh: 'คุณซื้ออันนี้มาจากไหน?',
      answerEn: 'where did you buy this?',
    ),
    SayItItem(
      id: 'where_did_you_find_it',
      promptTh: 'คุณเจอมันที่ไหน?',
      answerEn: 'where did you find it?',
    ),
    SayItItem(
      id: 'where_did_you_go',
      promptTh: 'คุณไปไหนมา?',
      answerEn: 'where did you go?',
    ),
    SayItItem(
      id: 'where_were_you_last_night',
      promptTh: 'เมื่อคืนคุณอยู่ไหน?',
      answerEn: 'where were you last night?',
    ),
    SayItItem(
      id: 'where_is_the_bathroom',
      promptTh: 'ห้องน้ำอยู่ไหน?',
      answerEn: 'where is the bathroom?',
      acceptedAnswers: ['where is the restroom?'],
    ),
    SayItItem(
      id: 'where_is_the_train_station',
      promptTh: 'สถานีรถไฟอยู่ไหน?',
      answerEn: 'where is the train station?',
    ),
    SayItItem(
      id: 'where_should_i_go',
      promptTh: 'ฉันควรไปที่ไหน?',
      answerEn: 'where should I go?',
    ),
    SayItItem(
      id: 'where_do_i_need_to_go',
      promptTh: 'ฉันต้องไปที่ไหน?',
      answerEn: 'where do I need to go?',
    ),
    SayItItem(
      id: 'where_are_we',
      promptTh: 'เราอยู่ที่ไหน?',
      answerEn: 'where are we?',
    ),
  ];

  static const _everyAny = <SayItItem>[
    SayItItem(
      id: 'everyone',
      promptTh: 'ทุกคน',
      answerEn: 'everyone',
      acceptedAnswers: ['every one'],
    ),
    SayItItem(
      id: 'everything',
      promptTh: 'ทุกสิ่ง / ทุกอย่าง',
      answerEn: 'everything',
      acceptedAnswers: ['every thing'],
    ),
    SayItItem(
      id: 'someone',
      promptTh: 'บางคน / ใครบางคน',
      answerEn: 'someone',
      acceptedAnswers: ['some one', 'somebody'],
    ),
    SayItItem(
      id: 'something',
      promptTh: 'บางสิ่ง / บางอย่าง',
      answerEn: 'something',
      acceptedAnswers: ['some thing'],
    ),
    SayItItem(
      id: 'anyone',
      promptTh: 'ใครก็ตาม',
      answerEn: 'anyone',
      acceptedAnswers: ['any one', 'anybody'],
    ),
    SayItItem(
      id: 'anything',
      promptTh: 'อะไรก็ตาม / สิ่งใดก็ตาม',
      answerEn: 'anything',
      acceptedAnswers: ['any thing'],
    ),
    SayItItem(
      id: 'no_one',
      promptTh: 'ไม่มีใคร',
      answerEn: 'no one',
      acceptedAnswers: ['nobody', 'no-one'],
    ),
    SayItItem(
      id: 'nothing',
      promptTh: 'ไม่มีอะไร',
      answerEn: 'nothing',
      acceptedAnswers: ['no thing'],
    ),
    SayItItem(
      id: 'everywhere',
      promptTh: 'ทุกที่',
      answerEn: 'everywhere',
      acceptedAnswers: ['every where'],
    ),
    SayItItem(
      id: 'somewhere',
      promptTh: 'บางที่ / ที่ไหนสักแห่ง',
      answerEn: 'somewhere',
      acceptedAnswers: ['some where'],
    ),
    SayItItem(
      id: 'anywhere',
      promptTh: 'ที่ไหนก็ได้',
      answerEn: 'anywhere',
      acceptedAnswers: ['any where'],
    ),
    SayItItem(
      id: 'nowhere',
      promptTh: 'ไม่มีที่ไหน',
      answerEn: 'nowhere',
      acceptedAnswers: ['no where'],
    ),
    SayItItem(
      id: 'every_time',
      promptTh: 'ทุกครั้ง',
      answerEn: 'every time',
    ),
    SayItItem(
      id: 'sometimes',
      promptTh: 'บางครั้ง',
      answerEn: 'sometimes',
      acceptedAnswers: ['some times', 'at times'],
    ),
    SayItItem(
      id: 'anytime',
      promptTh: 'เมื่อไหร่ก็ได้',
      answerEn: 'anytime',
      acceptedAnswers: ['any time'],
    ),
    SayItItem(
      id: 'anyway',
      promptTh: 'ยังไงก็ตาม',
      answerEn: 'anyway',
    ),
    SayItItem(
      id: 'any_way',
      promptTh: 'ยังไงก็ได้',
      answerEn: 'any way',
    ),
    SayItItem(
      id: 'however',
      promptTh: 'อย่างไรก็ตาม',
      answerEn: 'however',
    ),
    SayItItem(
      id: 'whatever_happens',
      promptTh: 'ไม่ว่าอะไรจะเกิดขึ้น',
      answerEn: 'whatever happens',
    ),
    SayItItem(
      id: 'whoever',
      promptTh: 'ไม่ว่าใคร',
      answerEn: 'whoever',
      acceptedAnswers: ['who ever'],
    ),
  ];

  static const _reactionsExpressions = <SayItItem>[
    SayItItem(
      id: 'what_the_hell',
      promptTh: 'อะไรวะเนี่ย!?',
      answerEn: 'what the hell?!',
      acceptedAnswers: [
        'what the hell?',
        'what the heck?',
        'what the fuck?',
        'what the fuck?!',
      ],
    ),
    SayItItem(
      id: 'damn_it',
      promptTh: 'เชี่ยเอ๊ย! / ให้ตายสิ!',
      answerEn: 'damn it!',
      acceptedAnswers: ['damn!', 'shit!', 'shit'],
    ),
    SayItItem(
      id: 'seriously',
      promptTh: 'เอาจริงดิ!?',
      answerEn: 'seriously?!',
      acceptedAnswers: ['seriously?', 'really?', 'are you serious?'],
    ),
    SayItItem(
      id: 'no_way',
      promptTh: 'ไม่มีทาง!',
      answerEn: 'no way!',
      acceptedAnswers: [
        'no way?',
        'absolutely not!',
        'not a chance!',
      ],
    ),
    SayItItem(
      id: 'are_you_kidding_me',
      promptTh: 'ล้อเล่นปะเนี่ย!?',
      answerEn: 'are you kidding me?!',
      acceptedAnswers: [
        'are you kidding me?',
        'are you kidding?',
        'are you serious?',
      ],
    ),
    SayItItem(
      id: 'what_the_heck',
      promptTh: 'อะไรกันเนี่ย!?',
      answerEn: 'what the heck?!',
      acceptedAnswers: [
        'what the heck?',
        'what the hell?',
        "what's going on?",
        'whats going on?',
      ],
    ),
    SayItItem(
      id: 'wow',
      promptTh: 'โอ้โห!',
      answerEn: 'wow!',
      acceptedAnswers: ['whoa!', 'oh my god!', 'holy crap!'],
    ),
    SayItItem(
      id: 'oh_my_god',
      promptTh: 'พระเจ้าช่วย!',
      answerEn: 'oh my God!',
      acceptedAnswers: [
        'oh my god!',
        'oh my gosh!',
        'my god!',
        'good god!',
      ],
    ),
    SayItItem(
      id: 'wait_a_minute',
      promptTh: 'เดี๋ยวนะ!',
      answerEn: 'wait a minute!',
      acceptedAnswers: ['wait!', 'hold on!', 'hang on!'],
    ),
    SayItItem(
      id: 'whoa_hold_on',
      promptTh: 'เดี๋ยวๆๆ!',
      answerEn: 'whoa, whoa, whoa!',
      acceptedAnswers: [
        'whoa!',
        'wait, wait, wait!',
        'hold on!',
        'wait wait wait',
      ],
    ),
    SayItItem(
      id: 'whats_wrong_with_you',
      promptTh: 'อะไรของแกเนี่ย?',
      answerEn: "what's wrong with you?!",
      acceptedAnswers: [
        "what's wrong with you?",
        "what's with you?",
        "what's your problem?",
      ],
    ),
    SayItItem(
      id: 'what_the_hell_wrong_with_you',
      promptTh: 'เป็นบ้าอะไรเนี่ย!?',
      answerEn: 'what the hell is wrong with you?!',
      acceptedAnswers: [
        'what the hell is wrong with you?',
        "what's wrong with you?",
        'what is wrong with you?',
      ],
    ),
    SayItItem(
      id: 'come_on_tsk',
      promptTh: 'โธ่เอ๊ย!',
      answerEn: 'come on!',
      acceptedAnswers: ['oh, come on!', "for god's sake!", 'for gods sake'],
    ),
    SayItItem(
      id: 'come_on_now',
      promptTh: 'เอาน่า!',
      answerEn: 'come on!',
      acceptedAnswers: ['come on now!', 'oh, come on!'],
    ),
    SayItItem(
      id: 'thats_enough',
      promptTh: 'พอได้แล้ว!',
      answerEn: "that's enough!",
      acceptedAnswers: ['enough!', 'stop it!', 'cut it out!'],
    ),
    SayItItem(
      id: 'whatever',
      promptTh: 'ช่างมันเถอะ',
      answerEn: 'whatever.',
      acceptedAnswers: ['whatever', 'never mind.', 'never mind', 'forget it.'],
    ),
    SayItItem(
      id: 'who_cares',
      promptTh: 'ใครจะสนล่ะ',
      answerEn: 'who cares?',
      acceptedAnswers: ['who gives a damn?'],
    ),
    SayItItem(
      id: 'fine',
      promptTh: 'ก็ได้ๆ',
      answerEn: 'fine!',
      acceptedAnswers: ['alright!', 'okay, fine!', 'okay fine'],
    ),
    SayItItem(
      id: 'thank_goodness',
      promptTh: 'โล่งอกไปที',
      answerEn: 'thank goodness!',
      acceptedAnswers: ['thank god!', 'what a relief!'],
    ),
    SayItItem(
      id: 'that_was_close',
      promptTh: 'เกือบไปแล้ว!',
      answerEn: 'that was close!',
      acceptedAnswers: [
        'that was a close one!',
        'close one!',
        'that was a close one',
      ],
    ),
  ];

  static const _thats = <SayItItem>[
    SayItItem(
      id: 'thats_right',
      promptTh: 'ใช่เลย',
      answerEn: "that's right.",
      acceptedAnswers: [
        "that's right.",
        "that's right",
        'thats right',
        'exactly.',
        'exactly',
        "that's correct.",
        "that's correct",
        'thats correct',
        'correct',
        'you got it',
        'right',
      ],
    ),
    SayItItem(
      id: 'thats_correct',
      promptTh: 'ถูกต้อง',
      answerEn: "that's correct.",
      acceptedAnswers: [
        "that's correct.",
        "that's correct",
        'thats correct',
        "that's right.",
        "that's right",
        'thats right',
        'correct',
        'right',
        'exactly',
      ],
    ),
    SayItItem(
      id: 'thats_okay',
      promptTh: 'ไม่เป็นไร',
      answerEn: "that's okay.",
      acceptedAnswers: [
        "that's okay.",
        "that's okay",
        'thats okay',
        "it's okay.",
        "it's okay",
        'its okay',
        'no problem.',
        'no problem',
        "that's fine.",
        "that's fine",
        'thats fine',
        'no worries',
        "don't worry",
      ],
    ),
    SayItItem(
      id: 'thats_me',
      promptTh: 'ฉันเอง',
      answerEn: "that's me.",
      acceptedAnswers: [
        "that's me.",
        "that's me",
        'thats me',
        "it's me.",
        "it's me",
        'its me',
        'me',
        'yeah thats me',
      ],
    ),
    SayItItem(
      id: 'thats_it',
      promptTh: 'แค่นั้นแหละ',
      answerEn: "that's it.",
      acceptedAnswers: [
        "that's it.",
        "that's it",
        'thats it',
        "that's all.",
        "that's all",
        'thats all',
        'all',
        'that is it',
        'that is all',
      ],
    ),
    SayItItem(
      id: 'thats_easy',
      promptTh: 'ง่ายมาก',
      answerEn: "that's easy.",
      acceptedAnswers: [
        "that's easy.",
        "that's easy",
        'thats easy',
        "it's easy.",
        "it's easy",
        'its easy',
        'easy.',
        'easy',
        'piece of cake',
        'no problem',
      ],
    ),
    SayItItem(
      id: 'thats_great',
      promptTh: 'เยี่ยมเลย',
      answerEn: "that's great.",
      acceptedAnswers: [
        "that's great.",
        "that's great",
        'thats great',
        "that's awesome.",
        "that's awesome",
        'thats awesome',
        'great!',
        'great',
        'awesome',
        "that's wonderful.",
        'wonderful',
      ],
    ),
    SayItItem(
      id: 'thats_nice',
      promptTh: 'ดีจัง',
      answerEn: "that's nice.",
      acceptedAnswers: [
        "that's nice.",
        "that's nice",
        'thats nice',
        'nice!',
        'nice',
        "that's lovely.",
        'lovely',
        'how nice',
      ],
    ),
    SayItItem(
      id: 'thats_really_good',
      promptTh: 'ดีมากเลย',
      answerEn: "that's really good.",
      acceptedAnswers: [
        "that's really good.",
        "that's really good",
        'thats really good',
        "that's very good.",
        "that's very good",
        'thats very good',
        'really good',
        'very good',
        "that's so good.",
        'so good',
      ],
    ),
    SayItItem(
      id: 'thats_bad',
      promptTh: 'แย่จัง',
      answerEn: "that's bad.",
      acceptedAnswers: [
        "that's bad.",
        "that's bad",
        'thats bad',
        "that's terrible.",
        "that's terrible",
        'thats terrible',
        'terrible',
        "that's awful.",
        'awful',
        'so bad',
      ],
    ),
    SayItItem(
      id: 'thats_too_bad',
      promptTh: 'น่าเสียดายจัง',
      answerEn: "that's too bad.",
      acceptedAnswers: [
        "that's too bad.",
        "that's too bad",
        'thats too bad',
        'too bad',
        'what a shame.',
        'what a shame',
        "that's a shame.",
        "that's a shame",
        'thats a shame',
        'a shame',
        'shame',
      ],
    ),
    SayItItem(
      id: 'thats_interesting',
      promptTh: 'น่าสนใจนะ',
      answerEn: "that's interesting.",
      acceptedAnswers: [
        "that's interesting.",
        "that's interesting",
        'thats interesting',
        'interesting.',
        'interesting',
        'hmm interesting',
        'thats so interesting',
      ],
    ),
    SayItItem(
      id: 'thats_funny',
      promptTh: 'ตลกดี',
      answerEn: "that's funny.",
      acceptedAnswers: [
        "that's funny.",
        "that's funny",
        'thats funny',
        'funny.',
        'funny',
        'hilarious',
        'so funny',
        "that's hilarious.",
      ],
    ),
    SayItItem(
      id: 'thats_weird',
      promptTh: 'แปลกจัง',
      answerEn: "that's weird.",
      acceptedAnswers: [
        "that's weird.",
        "that's weird",
        'thats weird',
        "that's strange.",
        "that's strange",
        'thats strange',
        'strange',
        'weird',
        'odd',
        "that's odd.",
      ],
    ),
    SayItItem(
      id: 'thats_crazy',
      promptTh: 'บ้าไปแล้ว',
      answerEn: "that's crazy.",
      acceptedAnswers: [
        "that's crazy.",
        "that's crazy",
        'thats crazy',
        "that's insane.",
        "that's insane",
        'thats insane',
        'insane',
        'crazy',
        "that's nuts.",
        'nuts',
        'thats nuts',
      ],
    ),
    SayItItem(
      id: 'is_that_true',
      promptTh: 'จริงเหรอเนี่ย',
      answerEn: 'is that true?',
      acceptedAnswers: [
        'is that true?',
        'is that true',
        'really?',
        'really',
        'for real?',
        'for real',
        'seriously?',
        'seriously',
        'is that for real',
        'you serious?',
      ],
    ),
    SayItItem(
      id: 'thats_true',
      promptTh: 'จริงนะ',
      answerEn: "that's true.",
      acceptedAnswers: [
        "that's true.",
        "that's true",
        'thats true',
        'true.',
        'true',
        'that is true',
        'yeah thats true',
        'its true',
        "it's true",
      ],
    ),
    SayItItem(
      id: 'thats_enough',
      promptTh: 'พอแล้ว',
      answerEn: "that's enough.",
      acceptedAnswers: [
        "that's enough.",
        "that's enough",
        'thats enough',
        'enough.',
        'enough',
        'stop',
        'that is enough',
        'okay enough',
      ],
    ),
    SayItItem(
      id: 'thats_what_i_mean',
      promptTh: 'นั่นแหละที่ฉันหมายถึง',
      answerEn: "that's what I mean.",
      acceptedAnswers: [
        "that's what I mean.",
        "that's what I mean",
        'thats what i mean',
        "that's exactly what I mean.",
        "that's exactly what I mean",
        'thats exactly what i mean',
        'exactly what i mean',
        'what i mean',
        'that is what i mean',
      ],
    ),
    SayItItem(
      id: 'thats_what_i_want',
      promptTh: 'นั่นแหละที่ฉันต้องการ',
      answerEn: "that's what I want.",
      acceptedAnswers: [
        "that's what I want.",
        "that's what I want",
        'thats what i want',
        "that's exactly what I want.",
        "that's exactly what I want",
        'thats exactly what i want',
        'exactly what i want',
        'what i want',
        'that is what i want',
      ],
    ),
  ];

  static const _firstConversation = <SayItItem>[
    SayItItem(
      id: 'fnd_hello',
      promptTh: 'สวัสดี',
      answerEn: 'Hello.',
      acceptedAnswers: ['Hello', 'Hi', 'Hi.', 'Hey', 'Hey.'],
    ),
    SayItItem(
      id: 'fnd_hi',
      promptTh: 'หวัดดี',
      answerEn: 'Hello.',
      acceptedAnswers: ['Hello', 'Hello.', 'Hi', 'Hi.', 'Hey', 'Hey.'],
    ),
    SayItItem(
      id: 'fnd_my_name_is_max',
      promptTh: 'ฉันชื่อ Max',
      answerEn: 'My name is Max.',
      acceptedAnswers: [
        'My name is Max',
        "I'm Max",
        "I'm Max.",
        'I am Max',
        'I am Max.',
      ],
    ),
    SayItItem(
      id: 'fnd_my_name_is_linda',
      promptTh: 'ฉันชื่อ Linda',
      answerEn: 'My name is Linda.',
      acceptedAnswers: [
        'My name is Linda',
        "I'm Linda",
        "I'm Linda.",
        'I am Linda',
        'I am Linda.',
      ],
    ),
    SayItItem(
      id: 'fnd_nice_to_meet_you',
      promptTh: 'ยินดีที่ได้รู้จัก',
      answerEn: 'Nice to meet you.',
      acceptedAnswers: [
        'Nice to meet you',
        'Nice meeting you',
        'Nice meeting you.',
      ],
    ),
    SayItItem(
      id: 'fnd_im_from_thailand',
      promptTh: 'ฉันมาจากไทย',
      answerEn: "I'm from Thailand.",
      acceptedAnswers: [
        "I'm from Thailand",
        'I am from Thailand',
        'I am from Thailand.',
        "I'm from Thai",
        'I am from Thai',
      ],
    ),
    SayItItem(
      id: 'fnd_im_from_japan',
      promptTh: 'ฉันมาจากญี่ปุ่น',
      answerEn: "I'm from Japan.",
      acceptedAnswers: [
        "I'm from Japan",
        'I am from Japan',
        'I am from Japan.',
      ],
    ),
    SayItItem(
      id: 'fnd_i_live_in_bangkok',
      promptTh: 'ฉันอยู่ที่กรุงเทพฯ',
      answerEn: 'I live in Bangkok.',
      acceptedAnswers: [
        'I live in Bangkok',
        'I live in Bangkok.',
        "I'm in Bangkok",
        'I am in Bangkok',
      ],
    ),
    SayItItem(
      id: 'fnd_i_live_in_chiang_mai',
      promptTh: 'ฉันอยู่ที่เชียงใหม่',
      answerEn: 'I live in Chiang Mai.',
      acceptedAnswers: [
        'I live in Chiang Mai',
        'I live in Chiang Mai.',
        'I live in Chiangmai',
        'I live in Chiangmai.',
      ],
    ),
    SayItItem(
      id: 'fnd_my_name_is_ken',
      promptTh: 'ฉันชื่อ Ken',
      answerEn: 'My name is Ken.',
      acceptedAnswers: [
        'My name is Ken',
        "I'm Ken",
        "I'm Ken.",
        'I am Ken',
        'I am Ken.',
      ],
    ),
    SayItItem(
      id: 'fnd_im_from_america',
      promptTh: 'ฉันมาจากอเมริกา',
      answerEn: "I'm from America.",
      acceptedAnswers: [
        "I'm from America",
        'I am from America',
        'I am from America.',
        "I'm from the USA",
        "I'm from the US",
        'I am from the USA',
      ],
    ),
    SayItItem(
      id: 'fnd_i_live_in_tokyo',
      promptTh: 'ฉันอยู่ที่โตเกียว',
      answerEn: 'I live in Tokyo.',
      acceptedAnswers: ['I live in Tokyo', 'I live in Tokyo.'],
    ),
    SayItItem(
      id: 'fnd_nice_to_meet_you_2',
      promptTh: 'ดีใจที่ได้รู้จักคุณ',
      answerEn: 'Nice to meet you.',
      acceptedAnswers: [
        'Nice to meet you',
        'Nice meeting you',
        'Nice meeting you.',
      ],
    ),
    SayItItem(
      id: 'fnd_hello_again',
      promptTh: 'ทักทายว่า Hello',
      answerEn: 'Hello.',
      acceptedAnswers: ['Hello', 'Hi', 'Hi.'],
    ),
  ];

  /// Offline fallback (minimal) — full pool lives on API.
  static const _bePolite = <SayItItem>[
    SayItItem(
      id: 'fnd_please',
      promptTh: 'ได้โปรด / กรุณา',
      answerEn: 'Please.',
      acceptedAnswers: ['Please'],
    ),
    SayItItem(
      id: 'fnd_thank_you',
      promptTh: 'ขอบคุณ',
      answerEn: 'Thank you.',
      acceptedAnswers: [
        'Thank you',
        'Thanks',
        'Thanks.',
        'Thank you very much',
        'Thank you very much.',
      ],
    ),
    SayItItem(
      id: 'fnd_youre_welcome',
      promptTh: 'ไม่เป็นไร / ด้วยความยินดี',
      answerEn: "You're welcome.",
      acceptedAnswers: [
        "You're welcome",
        'You are welcome',
        'You are welcome.',
        'No problem',
        'No problem.',
      ],
    ),
    SayItItem(
      id: 'fnd_excuse_me',
      promptTh: 'ขอโทษนะ (เรียกความสนใจ)',
      answerEn: 'Excuse me.',
      acceptedAnswers: ['Excuse me', 'Pardon me', 'Pardon me.'],
    ),
    SayItItem(
      id: 'fnd_sorry',
      promptTh: 'ขอโทษ',
      answerEn: 'Sorry.',
      acceptedAnswers: [
        'Sorry',
        "I'm sorry",
        "I'm sorry.",
        'I am sorry',
        'I am sorry.',
      ],
    ),
    SayItItem(
      id: 'fnd_please_help_me',
      promptTh: 'ช่วยฉันหน่อยได้ไหม',
      answerEn: 'Please help me.',
      acceptedAnswers: [
        'Please help me',
        'Help me, please',
        'Help me please',
        'Help me please.',
      ],
    ),
    SayItItem(
      id: 'fnd_im_sorry',
      promptTh: 'ฉันขอโทษ',
      answerEn: "I'm sorry.",
      acceptedAnswers: [
        "I'm sorry",
        'I am sorry',
        'I am sorry.',
        'Sorry',
        'Sorry.',
      ],
    ),
  ];

  /// Offline fallback (minimal) — full pool lives on API.
  static const _dailyTime = <SayItItem>[
    SayItItem(
      id: 'fnd_its_seven_oclock',
      promptTh: 'ตอนนี้เจ็ดโมง',
      answerEn: "It's seven o'clock.",
      acceptedAnswers: [
        "It's seven o'clock",
        "It is seven o'clock",
        "It is seven o'clock.",
        "It's 7 o'clock",
        "It's 7 o'clock.",
      ],
    ),
    SayItItem(
      id: 'fnd_its_seven_thirty',
      promptTh: 'ตอนนี้เจ็ดโมงครึ่ง',
      answerEn: "It's seven thirty.",
      acceptedAnswers: [
        "It's seven thirty",
        'It is seven thirty',
        'It is seven thirty.',
        "It's 7:30",
        "It's 7:30.",
      ],
    ),
    SayItItem(
      id: 'fnd_i_wake_up_at_seven',
      promptTh: 'ฉันตื่นนอนตอนเจ็ดโมง',
      answerEn: 'I wake up at seven.',
      acceptedAnswers: [
        'I wake up at seven',
        'I wake up at 7',
        'I wake up at 7.',
        'I get up at seven',
        'I get up at seven.',
      ],
    ),
    SayItItem(
      id: 'fnd_i_sleep_at_ten',
      promptTh: 'ฉันนอนตอนสิบโมง',
      answerEn: 'I sleep at ten.',
      acceptedAnswers: [
        'I sleep at ten',
        'I sleep at 10',
        'I sleep at 10.',
        'I go to bed at ten',
        'I go to bed at ten.',
      ],
    ),
    SayItItem(
      id: 'fnd_its_eight_oclock',
      promptTh: 'ตอนนี้แปดโมง',
      answerEn: "It's eight o'clock.",
      acceptedAnswers: [
        "It's eight o'clock",
        "It is eight o'clock",
        "It is eight o'clock.",
        "It's 8 o'clock",
        "It's 8 o'clock.",
      ],
    ),
    SayItItem(
      id: 'fnd_i_wake_up_at_six',
      promptTh: 'ฉันตื่นนอนตอนหกโมง',
      answerEn: 'I wake up at six.',
      acceptedAnswers: [
        'I wake up at six',
        'I wake up at 6',
        'I wake up at 6.',
        'I get up at six',
        'I get up at six.',
      ],
    ),
    SayItItem(
      id: 'fnd_its_ten_oclock',
      promptTh: 'ตอนนี้สิบโมง',
      answerEn: "It's ten o'clock.",
      acceptedAnswers: [
        "It's ten o'clock",
        "It is ten o'clock",
        "It is ten o'clock.",
        "It's 10 o'clock",
        "It's 10 o'clock.",
      ],
    ),
  ];

  /// Offline fallback (minimal) — full pool lives on API.
  static const _survival = <SayItItem>[
    SayItItem(
      id: 'fnd_i_dont_understand',
      promptTh: 'ฉันไม่เข้าใจ',
      answerEn: 'I don\'t understand.',
      acceptedAnswers: [
        'I don\'t understand',
        'I do not understand',
        'I do not understand.',
      ],
    ),
    SayItItem(
      id: 'fnd_speak_more_slowly',
      promptTh: 'พูดช้าลงหน่อยได้ไหม',
      answerEn: 'Can you speak more slowly?',
      acceptedAnswers: [
        'Can you speak more slowly',
        'Could you speak more slowly?',
        'Could you speak more slowly',
        'Please speak more slowly',
        'Please speak more slowly.',
      ],
    ),
    SayItItem(
      id: 'fnd_what_does_that_mean',
      promptTh: 'นั่นหมายความว่าอะไร',
      answerEn: 'What does that mean?',
      acceptedAnswers: [
        'What does that mean',
        'What does this mean?',
        'What does this mean',
      ],
    ),
    SayItItem(
      id: 'fnd_say_that_again',
      promptTh: 'พูดอีกครั้งได้ไหม',
      answerEn: 'Can you say that again?',
      acceptedAnswers: [
        'Can you say that again',
        'Could you say that again?',
        'Could you say that again',
        'Can you repeat that?',
        'Can you repeat that',
      ],
    ),
    SayItItem(
      id: 'fnd_how_do_you_say_this',
      promptTh: 'อันนี้ภาษาอังกฤษพูดว่าอะไร',
      answerEn: 'How do you say this in English?',
      acceptedAnswers: [
        'How do you say this in English',
        'How do you say that in English?',
        'How do you say that in English',
      ],
    ),
    SayItItem(
      id: 'fnd_survival_thank_you',
      promptTh: 'ขอบคุณ',
      answerEn: 'Thank you.',
      acceptedAnswers: [
        'Thank you',
        'Thanks',
        'Thanks.',
      ],
    ),
    SayItItem(
      id: 'fnd_can_you_help_me',
      promptTh: 'ช่วยฉันได้ไหม',
      answerEn: 'Can you help me?',
      acceptedAnswers: [
        'Can you help me',
        'Could you help me?',
        'Could you help me',
        'Please help me',
        'Please help me.',
      ],
    ),
  ];

  /// Offline fallback (minimal) — full pool lives on API.
  static const _peopleFamily = <SayItItem>[
    SayItItem(
      id: 'fnd_i_am_a_student',
      promptTh: 'ฉันเป็นนักเรียน',
      answerEn: 'I am a student.',
      acceptedAnswers: [
        'I am a student',
        'I\'m a student',
        'I\'m a student.',
      ],
    ),
    SayItItem(
      id: 'fnd_you_are_my_friend',
      promptTh: 'คุณเป็นเพื่อนของฉัน',
      answerEn: 'You are my friend.',
      acceptedAnswers: [
        'You are my friend',
        'You\'re my friend',
        'You\'re my friend.',
      ],
    ),
    SayItItem(
      id: 'fnd_he_is_my_father',
      promptTh: 'เขาเป็นพ่อของฉัน',
      answerEn: 'He is my father.',
      acceptedAnswers: [
        'He is my father',
        'He\'s my father',
        'He\'s my father.',
        'He is my dad',
        'He is my dad.',
      ],
    ),
    SayItItem(
      id: 'fnd_she_is_my_sister',
      promptTh: 'เธอเป็นน้องสาว/พี่สาวของฉัน',
      answerEn: 'She is my sister.',
      acceptedAnswers: [
        'She is my sister',
        'She\'s my sister',
        'She\'s my sister.',
      ],
    ),
    SayItItem(
      id: 'fnd_it_is_my_bag',
      promptTh: 'มันเป็นกระเป๋าของฉัน',
      answerEn: 'It is my bag.',
      acceptedAnswers: [
        'It is my bag',
        'It\'s my bag',
        'It\'s my bag.',
      ],
    ),
    SayItItem(
      id: 'fnd_this_is_my_family',
      promptTh: 'นี่คือครอบครัวของฉัน',
      answerEn: 'This is my family.',
      acceptedAnswers: [
        'This is my family',
      ],
    ),
    SayItItem(
      id: 'fnd_this_is_my_mother',
      promptTh: 'นี่คือแม่ของฉัน',
      answerEn: 'This is my mother.',
      acceptedAnswers: [
        'This is my mother',
        'This is my mom',
        'This is my mom.',
      ],
    ),
  ];

  /// Offline fallback (minimal) — full pool lives on API.
  static const _numbersShopping = <SayItItem>[
    SayItItem(
      id: 'fnd_how_much_is_it',
      promptTh: 'อันนี้ราคาเท่าไหร่',
      answerEn: 'How much is it?',
      acceptedAnswers: [
        'How much is it',
        'How much does it cost?',
        'How much does it cost',
      ],
    ),
    SayItItem(
      id: 'fnd_its_five_dollars',
      promptTh: 'ราคาห้าดอลลาร์',
      answerEn: 'It\'s five dollars.',
      acceptedAnswers: [
        'It\'s five dollars',
        'It is five dollars',
        'It is five dollars.',
        'It\'s \$5',
        'It\'s \$5.',
      ],
    ),
    SayItItem(
      id: 'fnd_its_cheap',
      promptTh: 'ถูก',
      answerEn: 'It\'s cheap.',
      acceptedAnswers: [
        'It\'s cheap',
        'It is cheap',
        'It is cheap.',
      ],
    ),
    SayItItem(
      id: 'fnd_its_expensive',
      promptTh: 'แพง',
      answerEn: 'It\'s expensive.',
      acceptedAnswers: [
        'It\'s expensive',
        'It is expensive',
        'It is expensive.',
      ],
    ),
    SayItItem(
      id: 'fnd_i_want_this',
      promptTh: 'ฉันอยากได้อันนี้',
      answerEn: 'I want this.',
      acceptedAnswers: [
        'I want this',
        'I\'d like this',
        'I\'d like this.',
      ],
    ),
    SayItItem(
      id: 'fnd_i_want_the_blue_bag',
      promptTh: 'ฉันอยากได้กระเป๋าสีน้ำเงิน',
      answerEn: 'I want the blue bag.',
      acceptedAnswers: [
        'I want the blue bag',
        'I\'d like the blue bag',
        'I\'d like the blue bag.',
        'I want a blue bag',
        'I want a blue bag.',
      ],
    ),
    SayItItem(
      id: 'fnd_ill_take_it',
      promptTh: 'ฉันเอาอันนี้',
      answerEn: 'I\'ll take it.',
      acceptedAnswers: [
        'I\'ll take it',
        'I will take it',
        'I will take it.',
        'I\'ll buy it',
        'I\'ll buy it.',
      ],
    ),
  ];

  /// Offline fallback (minimal) — full pool lives on API.
  static const _aboutMe = <SayItItem>[
    SayItItem(
      id: 'fnd_i_like_coffee',
      promptTh: 'ฉันชอบกาแฟ',
      answerEn: 'I like coffee.',
      acceptedAnswers: [
        'I like coffee',
      ],
    ),
    SayItItem(
      id: 'fnd_i_dont_like_tea',
      promptTh: 'ฉันไม่ชอบชา',
      answerEn: 'I don\'t like tea.',
      acceptedAnswers: [
        'I don\'t like tea',
        'I do not like tea',
        'I do not like tea.',
      ],
    ),
    SayItItem(
      id: 'fnd_i_want_water',
      promptTh: 'ฉันอยากได้น้ำ',
      answerEn: 'I want water.',
      acceptedAnswers: [
        'I want water',
        'I\'d like water',
        'I\'d like water.',
        'I want some water',
        'I want some water.',
      ],
    ),
    SayItItem(
      id: 'fnd_i_need_help',
      promptTh: 'ฉันต้องการความช่วยเหลือ',
      answerEn: 'I need help.',
      acceptedAnswers: [
        'I need help',
        'I need some help',
        'I need some help.',
      ],
    ),
    SayItItem(
      id: 'fnd_i_have_a_dog',
      promptTh: 'ฉันมีสุนัข',
      answerEn: 'I have a dog.',
      acceptedAnswers: [
        'I have a dog',
      ],
    ),
    SayItItem(
      id: 'fnd_i_can_swim',
      promptTh: 'ฉันว่ายน้ำได้',
      answerEn: 'I can swim.',
      acceptedAnswers: [
        'I can swim',
      ],
    ),
    SayItItem(
      id: 'fnd_i_cant_drive',
      promptTh: 'ฉันขับรถไม่ได้',
      answerEn: 'I can\'t drive.',
      acceptedAnswers: [
        'I can\'t drive',
        'I cannot drive',
        'I cannot drive.',
      ],
    ),
  ];

  /// Offline fallback (minimal) — full pool lives on API.
  static const _askMe = <SayItItem>[
    SayItItem(
      id: 'fnd_where_is_the_bathroom',
      promptTh: 'ห้องน้ำอยู่ที่ไหน',
      answerEn: 'Where is the bathroom?',
      acceptedAnswers: [
        'Where is the bathroom',
        'Where\'s the bathroom?',
        'Where\'s the bathroom',
        'Where is the toilet?',
        'Where is the toilet',
      ],
    ),
    SayItItem(
      id: 'fnd_who_is_that',
      promptTh: 'นั่นคือใคร',
      answerEn: 'Who is that?',
      acceptedAnswers: [
        'Who is that',
        'Who\'s that?',
        'Who\'s that',
      ],
    ),
    SayItItem(
      id: 'fnd_what_is_this',
      promptTh: 'นี่คืออะไร',
      answerEn: 'What is this?',
      acceptedAnswers: [
        'What is this',
        'What\'s this?',
        'What\'s this',
      ],
    ),
    SayItItem(
      id: 'fnd_how_are_you',
      promptTh: 'สบายดีไหม',
      answerEn: 'How are you?',
      acceptedAnswers: [
        'How are you',
        'How are you doing?',
        'How are you doing',
      ],
    ),
    SayItItem(
      id: 'fnd_where_is_the_station',
      promptTh: 'สถานีอยู่ที่ไหน',
      answerEn: 'Where is the station?',
      acceptedAnswers: [
        'Where is the station',
        'Where\'s the station?',
        'Where\'s the station',
        'Where is the train station?',
        'Where is the train station',
      ],
    ),
    SayItItem(
      id: 'fnd_who_is_she',
      promptTh: 'เธอคือใคร',
      answerEn: 'Who is she?',
      acceptedAnswers: [
        'Who is she',
        'Who\'s she?',
        'Who\'s she',
      ],
    ),
    SayItItem(
      id: 'fnd_what_is_that',
      promptTh: 'นั่นคืออะไร',
      answerEn: 'What is that?',
      acceptedAnswers: [
        'What is that',
        'What\'s that?',
        'What\'s that',
      ],
    ),
  ];
}
