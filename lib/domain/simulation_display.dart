import 'entities/entities.dart';
import '../core/config/content_locale.dart';
import '../core/services/gemini_tts_voices.dart';

class SimulationBriefings {
  static const _bannerAssets = <String, String>{
    // Foundation missions reuse suitable Adventure art where possible.
    'foundation_first_conversation':
        'assets/images/missions/foundation_meet_max.webp',
    'foundation_survival_help': 'assets/images/missions/ask_help_easy.webp',
    'foundation_talk_about_family':
        'assets/images/missions/foundation_talk_about_family.webp',
    'foundation_buy_something':
        'assets/images/missions/foundation_buy_something.webp',
    'foundation_three_things_about_me':
        'assets/images/missions/small_talk_easy.webp',
    'foundation_ask_for_a_place': 'assets/images/missions/ask_help_easy.webp',
    'foundation_v7_u02n04':
        'assets/images/missions/foundation_help_me_understand.webp',
    'foundation_v7_u03n06':
        'assets/images/missions/foundation_meet_a_classmate.webp',
    'foundation_v7_u04n06':
        'assets/images/missions/foundation_meet_my_family.webp',
    'foundation_v7_u06n08':
        'assets/images/missions/foundation_find_the_right_one.webp',
    'foundation_v7_u07n07':
        'assets/images/missions/foundation_before_class.webp',
    'foundation_v7_u08n10':
        'assets/images/missions/foundation_join_the_class.webp',
    'foundation_v7_u09n09':
        'assets/images/missions/foundation_buy_a_movie_ticket.webp',
    'foundation_v7_u10n07':
        'assets/images/missions/foundation_order_a_drink.webp',
    'foundation_v7_u11n06':
        'assets/images/missions/foundation_find_something_we_can_do.webp',
    'foundation_v7_u12n08':
        'assets/images/missions/foundation_make_a_morning_plan.webp',
    'foundation_v7_u13n06':
        'assets/images/missions/foundation_a_quick_update.webp',
    'foundation_v7_u14n06':
        'assets/images/missions/join_english_club_easy.webp',
    'foundation_v7_u14n15':
        'assets/images/missions/foundation_meet_your_teacher.webp',
    'foundation_v7_u14tn21':
        'assets/images/missions/foundation_buy_a_movie_ticket.webp',
    'foundation_v7_u15n08': 'assets/images/missions/ask_help_easy.webp',
    'foundation_v7_u16n05': 'assets/images/missions/meet_new_friend_easy.webp',
    'a2_c01n09': 'assets/images/missions/a2_c01n09.webp',
    'a2_c02n12': 'assets/images/missions/a2_c02n12.webp',
    'a2_c03n11': 'assets/images/missions/a2_c03n11.webp',
    'a2_c04n10': 'assets/images/missions/a2_c04n10.webp',
    'a2_c05n10': 'assets/images/missions/a2_c05n10.webp',
    'a2_c06n11': 'assets/images/missions/a2_c06n11.webp',
    'a2_c07n11': 'assets/images/missions/a2_c07n11.webp',
    'coffee_order_easy': 'assets/images/missions/coffee_order_easy.webp',
    'restaurant_order_easy':
        'assets/images/missions/restaurant_order_easy.webp',
    'business_meeting_easy':
        'assets/images/missions/business_meeting_easy.webp',
    'business_phone_easy': 'assets/images/missions/business_phone_easy.webp',
    'meet_client_easy': 'assets/images/missions/meet_client_easy.webp',
    'hotel_checkin_easy': 'assets/images/missions/hotel_checkin_easy.webp',
    'taxi_ride_easy': 'assets/images/missions/taxi_ride_easy.webp',
    'airport_checkin_easy': 'assets/images/missions/airport_checkin_easy.webp',
    'movie_tickets_easy': 'assets/images/missions/movie_tickets_easy.webp',
    'pharmacy_easy': 'assets/images/missions/pharmacy_easy.webp',
    'doctor_visit_easy': 'assets/images/missions/doctor_visit_easy.webp',
    'ask_help_easy': 'assets/images/missions/ask_help_easy.webp',
    'meet_new_friend_easy': 'assets/images/missions/meet_new_friend_easy.webp',
    'join_english_club_easy':
        'assets/images/missions/join_english_club_easy.webp',
    'small_talk_easy': 'assets/images/missions/small_talk_easy.webp',
    'talk_about_trip_easy': 'assets/images/missions/talk_about_trip_easy.webp',
    'catch_up_old_friend_easy':
        'assets/images/missions/catch_up_old_friend_easy.webp',
    'explain_what_happened_easy':
        'assets/images/missions/explain_what_happened_easy.webp',
    'what_were_you_doing_easy':
        'assets/images/missions/what_were_you_doing_easy.webp',
  };

  static const _bannerEmojis = <String, String>{
    'foundation_first_conversation': '🤝',
    'foundation_survival_help': '🛟',
    'foundation_talk_about_family': '👨‍👩‍👧',
    'foundation_buy_something': '🛍️',
    'foundation_three_things_about_me': '💬',
    'foundation_ask_for_a_place': '📍',
    'foundation_v7_u02n04': '🛟',
    'foundation_v7_u03n06': '🤝',
    'foundation_v7_u04n06': '👨‍👩‍👧',
    'foundation_v7_u06n08': '🛍️',
    'foundation_v7_u07n07': '📱',
    'foundation_v7_u08n10': '🗣️',
    'foundation_v7_u09n09': '🎫',
    'foundation_v7_u10n07': '☕',
    'foundation_v7_u11n06': '🏊',
    'foundation_v7_u12n08': '☀️',
    'foundation_v7_u13n06': '📱',
    'foundation_v7_u14n06': '❓',
    'foundation_v7_u14n15': '🏫',
    'foundation_v7_u14tn21': '🎬',
    'foundation_v7_u15n08': '📍',
    'foundation_v7_u16n05': '⭐',
    'a2_c01n09': '🧭',
    'a2_c02n12': '⏰',
    'a2_c03n11': '🏠',
    'a2_c04n10': '🎉',
    'a2_c05n10': '🌳',
    'a2_c06n11': '🎸',
    'a2_c07n11': '🎬',
    'coffee_order_easy': '☕',
    'restaurant_order_easy': '🍽️',
    'business_meeting_easy': '💼',
    'business_phone_easy': '☎️',
    'meet_client_easy': '🤝',
    'hotel_checkin_easy': '🏨',
    'taxi_ride_easy': '🚕',
    'airport_checkin_easy': '✈️',
    'movie_tickets_easy': '🍿',
    'pharmacy_easy': '💊',
    'doctor_visit_easy': '🩺',
    'ask_help_easy': '🚓',
    'meet_new_friend_easy': '🤝',
    'join_english_club_easy': '🗣️',
    'small_talk_easy': '💬',
    'talk_about_trip_easy': '✈️',
    'catch_up_old_friend_easy': '🏫',
    'explain_what_happened_easy': '😩',
    'what_were_you_doing_easy': '🌙',
  };

  /// The in-fiction character who speaks in each mission (not Teacher B).
  static const _speakerNames = <String, String>{
    'coffee_order_easy': 'Sam',
    'restaurant_order_easy': 'Mia',
    'movie_tickets_easy': 'Riley',
    'hotel_checkin_easy': 'Jamie',
    'taxi_ride_easy': 'Carlos',
    'airport_checkin_easy': 'Nina',
    'meet_client_easy': 'Jordan',
    'business_meeting_easy': 'Alex',
    'business_phone_easy': 'Taylor',
    'pharmacy_easy': 'Dr. Kim',
    'doctor_visit_easy': 'Dr. Lee',
    'ask_help_easy': 'Chris',
    'meet_new_friend_easy': 'Max',
    'foundation_first_conversation': 'Max',
    'foundation_v7_u02n04': 'John',
    'foundation_v7_u03n06': 'Max',
    'foundation_v7_u04n06': 'Max',
    'foundation_v7_u06n08': 'Mali',
    'foundation_v7_u07n07': 'Max',
    'foundation_v7_u08n10': 'John',
    'foundation_v7_u09n09': 'Mali',
    'foundation_v7_u10n07': 'Minnie',
    'foundation_v7_u11n06': 'Max',
    'foundation_v7_u12n08': 'Max',
    'foundation_v7_u13n06': 'May',
    'foundation_v7_u14n06': 'John',
    'foundation_v7_u14n15': 'Mali',
    'foundation_v7_u14tn21': 'Mali',
    'foundation_v7_u15n08': 'John',
    'foundation_v7_u16n05': 'Max',
    'a2_c01n09': 'Nina',
    'a2_c02n12': 'Nina',
    'a2_c03n11': 'May',
    'a2_c04n10': 'Nina',
    'a2_c05n10': 'Bogy',
    'a2_c06n11': 'Teacher Bee',
    'a2_c07n11': 'May',
    'join_english_club_easy': 'Leo',
    'small_talk_easy': 'Emma',
    'talk_about_trip_easy': 'Jamie',
    'catch_up_old_friend_easy': 'Alex',
    'explain_what_happened_easy': 'Taylor',
    'what_were_you_doing_easy': 'Sam',
  };

  static const _displayAliases = <String, String>{
    'foundation_v7_u16n10': 'foundation_v7_u16n05',
  };

  static String _displayId(String simulationId) =>
      _displayAliases[simulationId] ?? simulationId;

  static String? bannerAssetFor(String simulationId) =>
      _bannerAssets[_displayId(simulationId)];

  /// Object id under `conversation-covers/{id}.webp` in Firebase Storage.
  static String bannerCoverIdFor(String simulationId) =>
      _displayId(simulationId);

  static String bannerEmojiFor(String simulationId) =>
      _bannerEmojis[_displayId(simulationId)] ?? '🎯';

  /// Speaker/character name for a mission, or null if unknown.
  static String? speakerNameFor(String simulationId) =>
      _speakerNames[_displayId(simulationId)];

  /// Optional Cloud TTS voice for a mission (e.g. Achird for Max).
  static String? ttsVoiceFor(String simulationId) {
    final id = _displayId(simulationId);
    if (id == 'a2_c01n09' || id == 'a2_c02n12' || id == 'a2_c04n10') {
      return GeminiTtsVoices.nina;
    }
    return GeminiTtsVoices.forNamedSpeaker(speakerNameFor(simulationId));
  }

  static String englishTitleFor(String simulationId) =>
      _englishTitles[_displayId(simulationId)] ?? '';

  static const _englishTitles = <String, String>{
    'foundation_first_conversation': 'First Conversation',
    'foundation_survival_help': 'Use Survival English',
    'foundation_talk_about_family': 'Talk About Family',
    'foundation_buy_something': 'Buy Something',
    'foundation_three_things_about_me': 'Three Things About Me',
    'foundation_ask_for_a_place': 'Ask for a Place',
    'foundation_v7_u02n04': 'Help Me Understand',
    'foundation_v7_u03n06': 'Meet a Classmate',
    'foundation_v7_u04n06': 'Meet My Family',
    'foundation_v7_u06n08': 'Find the Right One',
    'foundation_v7_u07n07': 'Before Class',
    'foundation_v7_u08n10': 'Join the Class',
    'foundation_v7_u09n09': 'Buy a Movie Ticket',
    'foundation_v7_u10n07': 'Order a Drink',
    'foundation_v7_u11n06': 'Find Something We Can Do',
    'foundation_v7_u12n08': 'Make a Morning Plan',
    'foundation_v7_u13n06': 'A Quick Update',
    'foundation_v7_u14n06': 'Plan My Class',
    'foundation_v7_u14n15': 'Meet Your Teacher',
    'foundation_v7_u14tn21': 'Plan a Movie',
    'foundation_v7_u15n08': 'Find the Room',
    'foundation_v7_u16n05': 'My First Day',
    'a2_c01n09': 'New Friends',
    'a2_c02n12': "A Thai Student's Day",
    'a2_c03n11': 'Home Tour',
    'a2_c04n10': "Who's Who?",
    'a2_c05n10': 'At the Park',
    'a2_c06n11': 'Pick a Club',
    'a2_c07n11': 'Movie Night',
    'coffee_order_easy': '(Ordering Coffee)',
    'restaurant_order_easy': '(Order at a Restaurant)',
    'business_meeting_easy': '(Schedule a Meeting)',
    'business_phone_easy': '(Business Phone Call)',
    'meet_client_easy': '(Meet a Client)',
    'hotel_checkin_easy': '(Hotel Check-in)',
    'taxi_ride_easy': '(Take a Taxi)',
    'airport_checkin_easy': '(Airport Check-in)',
    'movie_tickets_easy': '(Buy Movie Tickets)',
    'pharmacy_easy': '(At the Pharmacy)',
    'doctor_visit_easy': '(Visit a Doctor)',
    'ask_help_easy': '(Ask for Help)',
    'meet_new_friend_easy': '(Meet a New Friend)',
    'join_english_club_easy': '(Join an English Club)',
    'small_talk_easy': '(Talk About Yourself)',
    'talk_about_trip_easy': '(Talk About Your Trip)',
    'catch_up_old_friend_easy': '(Catch Up With an Old Friend)',
    'explain_what_happened_easy': '(Explain What Happened)',
    'what_were_you_doing_easy': '(What Were You Doing?)',
  };

  static const _englishMissionTitles = <String, String>{
    'foundation_first_conversation': 'First Conversation',
    'foundation_survival_help': 'Use Survival English',
    'foundation_talk_about_family': 'Talk About Family',
    'foundation_buy_something': 'Buy Something',
    'foundation_three_things_about_me': 'Three Things About Me',
    'foundation_ask_for_a_place': 'Ask for a Place',
    'foundation_v7_u02n04': 'Help Me Understand',
    'foundation_v7_u03n06': 'Meet a Classmate',
    'foundation_v7_u04n06': 'Meet My Family',
    'foundation_v7_u06n08': 'Find the Right One',
    'foundation_v7_u07n07': 'Before Class',
    'foundation_v7_u08n10': 'Join the Class',
    'foundation_v7_u09n09': 'Buy a Movie Ticket',
    'foundation_v7_u10n07': 'Order a Drink',
    'foundation_v7_u11n06': 'Find Something We Can Do',
    'foundation_v7_u12n08': 'Make a Morning Plan',
    'foundation_v7_u13n06': 'A Quick Update',
    'foundation_v7_u14n06': 'Plan My Class',
    'foundation_v7_u14n15': 'Meet Your Teacher',
    'foundation_v7_u14tn21': 'Plan a Movie',
    'foundation_v7_u15n08': 'Find the Room',
    'foundation_v7_u16n05': 'My First Day',
    'coffee_order_easy': 'Your First Coffee in NYC',
    'restaurant_order_easy': 'Dinner at a Restaurant',
    'movie_tickets_easy': 'Buy Movie Tickets and Pick Seats',
    'hotel_checkin_easy': 'Hotel Check-in',
    'taxi_ride_easy': 'Catch a Taxi to Your Destination',
    'airport_checkin_easy': 'Airport Check-in',
    'meet_client_easy': 'Meet a Client for the First Time',
    'business_meeting_easy': 'Schedule a Meeting',
    'business_phone_easy': 'Business Phone Call',
    'pharmacy_easy': 'At the Pharmacy When You Feel Sick',
    'doctor_visit_easy': 'Visit a Doctor When Unwell',
    'ask_help_easy': 'Ask for Emergency Help',
    'meet_new_friend_easy': 'Meet a New Friend',
    'join_english_club_easy': 'Join an English Club',
    'small_talk_easy': 'Talk About Yourself',
    'talk_about_trip_easy': 'Talk About Your Trip',
    'catch_up_old_friend_easy': 'Catch Up With an Old Friend',
    'explain_what_happened_easy': 'Explain What Happened',
    'what_were_you_doing_easy': 'What Were You Doing?',
  };

  static const _englishScenarios = <String, String>{
    'foundation_first_conversation':
        'You meet a new classmate, say hello, share your name and where you are from, then answer a simple Yes / No / Maybe question.',
    'foundation_survival_help':
        'You cannot follow what someone said, so you use three survival lines: you do not understand, please speak slowly, and what does that mean.',
    'foundation_talk_about_family':
        'A new friend asks about your family. Share three short facts in your own words.',
    'foundation_buy_something':
        'You walk into a shop, pick one item, ask the price, then decide to buy it or not.',
    'foundation_three_things_about_me':
        'A new classmate asks three easy things: what you like, what you want, and what you can do.',
    'foundation_ask_for_a_place':
        'You ask where a place is, then say thank you and goodbye.',
    'foundation_v7_u02n04':
        'You miss a name, ask the speaker to repeat or slow down, then thank them.',
    'foundation_v7_u03n06':
        'You meet a classmate named Max and talk about how you both feel.',
    'foundation_v7_u04n06':
        'You brought a family photo for Max. Introduce two people in it and say their jobs. Real or made-up family is fine.',
    'foundation_v7_u06n08':
        'You choose the bag you want: the small red one nearby or the big blue one farther away.',
    'foundation_v7_u07n07':
        'Before class, Max mixes up a phone and a book. Confirm which things are yours and which are his.',
    'foundation_v7_u08n10':
        'You join a class at the desk: give your name, confirm it, then say your age.',
    'foundation_v7_u09n09':
        'You buy one movie ticket for Friday at ten: confirm the showtime, ask the price, then pay.',
    'foundation_v7_u10n07':
        'Say whether you like coffee, order tea, coffee, or water, then thank the server when you get it.',
    'foundation_v7_u11n06':
        'By the pool, Max asks if you can swim. Answer, then ask if he can cook.',
    'foundation_v7_u12n08':
        'With Max, say what time you wake up, whether you work on Friday, then confirm the morning meet-up.',
    'foundation_v7_u13n06':
        'You are cooking, and Max is eating nearby. May calls and asks what you and Max are doing.',
    'foundation_v7_u14n06':
        'Ask which day, what time, and which room the class is in. The helper answers only what you ask.',
    'foundation_v7_u14n15':
        'You arrive at the school building and see a photo of a new teacher on the desk. Ask Mali who he is, where he is, and where that room is.',
    'foundation_v7_u14tn21':
        'At Mali\'s ticket desk. Ask the movie day, showtime, and price of one ticket.',
    'foundation_v7_u15n08':
        'You need Room 2, the bathroom, and your bag left with this staff member. Ask for each place.',
    'foundation_v7_u16n05':
        'On your first class day you meet Max, introduce yourself, and ask one useful question.',
    'coffee_order_easy':
        'You just walked into a coffee shop one morning in New York, and a barista comes over to greet you and take your order.',
    'restaurant_order_easy':
        'You are having dinner at a restaurant in the city, looking at the menu while a server comes to take your order.',
    'movie_tickets_easy':
        'On a bright Saturday evening, you want to see your favorite movie at the cinema. You walk to the ticket counter to buy tickets and pick the best seats.',
    'hotel_checkin_easy':
        'You have arrived at a hotel in London after a long flight. You are in the lobby and need to check in for your reservation.',
    'taxi_ride_easy':
        'You are waiting for a taxi on a busy city street and need to get to your booked destination.',
    'airport_checkin_easy':
        'You arrive at the airport before your flight and need to check in at the airline counter.',
    'meet_client_easy':
        'You arrive at a client office for your first meeting and need to introduce yourself.',
    'business_meeting_easy':
        'You need to call an international partner to schedule a meeting for a new project and find a time that works for both of you.',
    'business_phone_easy':
        'You need to call a client to share a project update and arrange the next follow-up.',
    'pharmacy_easy':
        'You have a headache and a fever while traveling abroad, so you walk into a pharmacy to explain your symptoms and buy medicine.',
    'doctor_visit_easy':
        'You feel unwell and visit a doctor at a clinic abroad.',
    'ask_help_easy':
        'You face an emergency abroad and need to ask someone nearby for help.',
    'meet_new_friend_easy':
        "You're taking a walk in the park when a friendly guy smiles and says hello. This is a great chance to make a new friend and have your first English conversation.",
    'join_english_club_easy':
        'You arrive at an English club orientation and need to introduce yourself to other members.',
    'small_talk_easy':
        'You meet Emma and talk about yourself — daily life, home, and work or school.',
    'talk_about_trip_easy':
        'You just got back from a trip. Your friend wants to know where you went, what you did, and how the trip was — a chance to share your story in English.',
    'catch_up_old_friend_easy':
        'You bump into an old school friend you have not seen in years. They want to talk about school days and what you used to do together.',
    'explain_what_happened_easy':
        'You arrived late today after a chaotic morning. A coworker asks what happened — you need to explain the events, why you were late, and how you felt.',
    'what_were_you_doing_easy':
        'This morning you are chatting with a friend about last night. You each share what you were doing and what happened along the way.',
  };

  static String englishMissionTitleFor(String simulationId) =>
      _englishMissionTitles[_displayId(simulationId)] ?? '';

  static String englishScenarioFor(String simulationId) =>
      _englishScenarios[_displayId(simulationId)] ?? '';

  static const _coffeeOrderEasy = SimulationConfig(
    simulationId: 'coffee_order_easy',
    title: 'สั่งกาแฟยามเช้า',
    missionNumber: 1,
    missionTitleTh: 'สั่งกาแฟแก้วแรกที่นิวยอร์ก',
    scenarioTh:
        'คุณเพิ่งเดินเข้าร้านกาแฟตอนเช้าในนิวยอร์ก และมีพนักงานบาริสต้าเดินเข้ามาทักทายพร้อมรับออเดอร์',
    goalsTh: [
      'สั่งเครื่องดื่ม',
      'ถามราคา',
      'ชำระเงิน / ขอบคุณ',
    ],
    goalsEn: [
      'Order a drink',
      'Ask the price',
      'Pay / say thank you',
    ],
    difficulty: 'easy',
    estimatedMinutes: 5,
    bananaCost: 1,
    systemInstruction: '',
    successCriteria: [
      'ordered_drink',
      'asked_price',
      'payment_completed',
    ],
    maxTurns: 8,
  );

  static const _businessMeetingEasy = SimulationConfig(
    simulationId: 'business_meeting_easy',
    title: 'นัดหมายเวลาประชุม',
    missionNumber: 2,
    missionTitleTh: 'นัดหมายเวลาประชุม',
    scenarioTh:
        'คุณต้องโทรศัพท์ไปหาพาร์ทเนอร์ชาวต่างชาติเพื่อขอนัดหมายเวลาคุยโปรเจกต์ใหม่ โดยเป้าหมายคือต้องหาวันและเวลาที่ลงตัวตรงกันให้ได้',
    goalsTh: [
      'เสนอเวลานัดหมาย',
      'ตกลงตารางเวลา',
      'ยืนยันการนัดหมาย',
    ],
    goalsEn: [
      'Suggest a meeting time',
      'Agree on a schedule',
      'Confirm the meeting',
    ],
    difficulty: 'easy',
    estimatedMinutes: 5,
    bananaCost: 1,
    systemInstruction: '',
    successCriteria: [
      'suggested_meeting_time',
      'agreed_schedule',
      'confirmed_meeting',
    ],
    maxTurns: 8,
  );

  static const _hotelCheckinEasy = SimulationConfig(
    simulationId: 'hotel_checkin_easy',
    title: 'เช็กอินที่โรงแรม',
    missionNumber: 1,
    missionTitleTh: 'เช็กอินที่โรงแรม',
    scenarioTh:
        'คุณเดินทางมาถึงโรงแรมที่ลอนดอนหลังจากไฟลท์อันยาวนาน ตอนนี้คุณอยู่ที่หน้าล็อบบี้และต้องการแจ้งพนักงานเพื่อเข้าพักตามที่จองไว้',
    goalsTh: [
      'เช็กอิน',
      'ยืนยันการจอง',
      'รับกุญแจห้อง',
    ],
    goalsEn: [
      'Check in',
      'Confirm your booking',
      'Receive your room key',
    ],
    difficulty: 'easy',
    estimatedMinutes: 5,
    bananaCost: 1,
    systemInstruction: '',
    successCriteria: [
      'checked_in',
      'confirmed_booking',
      'received_room_key',
    ],
    maxTurns: 8,
  );

  static const _movieTicketsEasy = SimulationConfig(
    simulationId: 'movie_tickets_easy',
    title: 'ซื้อตั๋วหนังและเลือกที่นั่ง',
    missionNumber: 3,
    missionTitleTh: 'ซื้อตั๋วหนังและเลือกที่นั่ง',
    scenarioTh:
        'เย็นวันเสาร์อันสดใส คุณอยากไปดูหนังเรื่องโปรดที่โรงภาพยนตร์ คุณต้องเดินไปที่ช่องขายตั๋วเพื่อซื้อตั๋วและเลือกทำเลที่นั่งที่ดีที่สุด',
    goalsTh: [
      'เลือกหนังและรอบฉาย',
      'เลือกที่นั่ง',
      'เพิ่มขนมหรือเครื่องดื่ม',
    ],
    goalsEn: [
      'Choose a movie and showtime',
      'Select your seats',
      'Add snacks or drinks',
    ],
    difficulty: 'easy',
    estimatedMinutes: 5,
    bananaCost: 1,
    systemInstruction: '',
    successCriteria: [
      'stated_movie_showtime',
      'selected_tickets_seats',
      'chosen_snacks_drinks',
    ],
    maxTurns: 8,
  );

  static const _pharmacyEasy = SimulationConfig(
    simulationId: 'pharmacy_easy',
    title: 'ร้านขายยากับอาการป่วย',
    missionNumber: 1,
    missionTitleTh: 'ร้านขายยากับอาการป่วย',
    scenarioTh:
        'คุณรู้สึกปวดหัวและมีไข้ระหว่างทริปต่างประเทศ จึงเดินเข้าไปในร้านขายยาเพื่ออธิบายอาการป่วยให้เภสัชกรฟังและซื้อยากลับไปทาน',
    goalsTh: [
      'อธิบายอาการ',
      'ซื้อยาที่เหมาะสม',
      'เข้าใจวิธีรับประทาน',
    ],
    goalsEn: [
      'Describe your symptoms',
      'Get the right medicine',
      'Understand how to take it',
    ],
    difficulty: 'easy',
    estimatedMinutes: 5,
    bananaCost: 1,
    systemInstruction: '',
    successCriteria: [
      'described_symptoms',
      'got_medicine',
      'understood_dosage',
    ],
    maxTurns: 8,
  );

  static SimulationConfig _stub({
    required String simulationId,
    required String title,
    required String missionTitleTh,
    required String scenarioTh,
    required List<String> goalsTh,
    required List<String> goalsEn,
    required List<String> successCriteria,
    int missionNumber = 1,
  }) {
    return SimulationConfig(
      simulationId: simulationId,
      title: title,
      missionNumber: missionNumber,
      missionTitleTh: missionTitleTh,
      scenarioTh: scenarioTh,
      goalsTh: goalsTh,
      goalsEn: goalsEn,
      difficulty: 'easy',
      estimatedMinutes: 5,
      bananaCost: 1,
      systemInstruction: '',
      successCriteria: successCriteria,
      maxTurns: 8,
    );
  }

  static final Map<String, SimulationConfig> _byId = {
    'coffee_order_easy': _coffeeOrderEasy,
    'restaurant_order_easy': _stub(
      simulationId: 'restaurant_order_easy',
      title: 'สั่งอาหารที่ร้านอาหาร',
      missionTitleTh: 'สั่งอาหารมื้อเย็นที่ร้านอาหาร',
      scenarioTh:
          'คุณมาทานอาหารเย็นที่ร้านอาหารในเมือง กำลังนั่งดูเมนูและพนักงานเดินมารับออเดอร์',
      goalsTh: const [
        'สั่งอาหาร',
        'ขอคำแนะนำ',
        'สั่งเครื่องดื่มหรือขอใบเสร็จ',
      ],
      goalsEn: const [
        'Order a meal',
        'Ask for a recommendation',
        'Order a drink or ask for the bill',
      ],
      successCriteria: const [
        'ordered_meal',
        'asked_recommendation',
        'ordered_drink_or_bill',
      ],
      missionNumber: 2,
    ),
    'business_meeting_easy': _businessMeetingEasy,
    'business_phone_easy': _stub(
      simulationId: 'business_phone_easy',
      title: 'โทรศัพท์ธุรกิจ',
      missionTitleTh: 'โทรศัพท์ธุรกิจ',
      scenarioTh:
          'คุณต้องโทรติดต่อลูกค้าเพื่อแจ้งความคืบหน้าโปรเจกต์และนัดหมายครั้งถัดไป',
      goalsTh: const [
        'แนะนำตัวเอง',
        'อัปเดตความคืบหน้าโปรเจกต์',
        'นัดหมายครั้งถัดไป',
      ],
      goalsEn: const [
        'Introduce yourself',
        'Give a project update',
        'Arrange a follow-up',
      ],
      successCriteria: const [
        'introduced_purpose',
        'summarized_progress',
        'scheduled_followup',
      ],
      missionNumber: 3,
    ),
    'meet_client_easy': _stub(
      simulationId: 'meet_client_easy',
      title: 'พบลูกค้าครั้งแรก',
      missionTitleTh: 'พบลูกค้าครั้งแรก',
      scenarioTh: 'คุณมาถึงออฟฟิศลูกค้าเพื่อพบปะครั้งแรกและนำเสนอตัวเอง',
      goalsTh: const [
        'แนะนำตัวเอง',
        'ตอบสนองความต้องการของลูกค้า',
        'ตกลงขั้นตอนถัดไป',
      ],
      goalsEn: const [
        'Introduce yourself',
        "Respond to the client's needs",
        'Agree on the next step',
      ],
      successCriteria: const [
        'introduced_self',
        'responded_to_client_needs',
        'proposed_next_steps',
      ],
      missionNumber: 1,
    ),
    'hotel_checkin_easy': _hotelCheckinEasy,
    'taxi_ride_easy': _stub(
      simulationId: 'taxi_ride_easy',
      title: 'เรียกแท็กซี่ไปจุดหมาย',
      missionTitleTh: 'เรียกแท็กซี่ไปจุดหมาย',
      scenarioTh:
          'คุณยืนรอแท็กซี่ข้างถนนในเมืองใหญ่ และต้องการไปสถานที่ที่จองไว้',
      goalsTh: const [
        'บอกจุดหมาย',
        'ถามใช้เวลานานแค่ไหน (How long does it take?)',
        'ยืนยันออกเดินทาง',
      ],
      goalsEn: const [
        'Say your destination',
        'Ask how long it takes (How long does it take?)',
        'Confirm you are ready to go',
      ],
      successCriteria: const [
        'stated_destination',
        'asked_duration',
        'confirmed_departure',
      ],
      missionNumber: 2,
    ),
    'airport_checkin_easy': _stub(
      simulationId: 'airport_checkin_easy',
      title: 'เช็กอินที่สนามบิน',
      missionTitleTh: 'เช็กอินที่สนามบิน',
      scenarioTh:
          'คุณมาถึงสนามบินก่อนเวลาบิน และต้องเช็กอินที่เคาน์เตอร์สายการบิน',
      goalsTh: const [
        'เช็กอินเที่ยวบิน',
        'ยืนยันเอกสารการเดินทาง',
        'รับบอร์ดดิ้งพาส',
      ],
      goalsEn: const [
        'Check in for your flight',
        'Confirm your travel documents',
        'Receive your boarding pass',
      ],
      successCriteria: const [
        'checked_in_flight',
        'confirmed_documents',
        'received_boarding_pass',
      ],
      missionNumber: 3,
    ),
    'movie_tickets_easy': _movieTicketsEasy,
    'pharmacy_easy': _pharmacyEasy,
    'doctor_visit_easy': _stub(
      simulationId: 'doctor_visit_easy',
      title: 'พบแพทย์เมื่อป่วย',
      missionTitleTh: 'พบแพทย์เมื่อป่วย',
      scenarioTh: 'คุณรู้สึกไม่สบายและมาพบแพทย์ที่คลินิกในต่างประเทศ',
      goalsTh: const [
        'อธิบายอาการ',
        'ตอบคำถามของหมอ',
        'เข้าใจการรักษา',
      ],
      goalsEn: const [
        'Describe your symptoms',
        "Answer the doctor's questions",
        'Understand the treatment',
      ],
      successCriteria: const [
        'described_symptoms',
        'answered_followup',
        'asked_treatment_advice',
      ],
      missionNumber: 2,
    ),
    'ask_help_easy': _stub(
      simulationId: 'ask_help_easy',
      title: 'ขอความช่วยเหลือฉุกเฉิน',
      missionTitleTh: 'ขอความช่วยเหลือฉุกเฉิน',
      scenarioTh:
          'คุณเจอสถานการณ์ฉุกเฉินในต่างประเทศและต้องขอความช่วยเหลือจากคนรอบข้าง',
      goalsTh: const [
        'อธิบายสถานการณ์',
        'บอกรายละเอียดที่สำคัญ',
        'ได้รับความช่วยเหลือที่ต้องการ',
      ],
      goalsEn: const [
        'Explain your situation',
        'Share the important details',
        'Get the help you need',
      ],
      successCriteria: const [
        'explained_situation',
        'shared_details',
        'got_help',
      ],
      missionNumber: 3,
    ),
    'meet_new_friend_easy': _stub(
      simulationId: 'meet_new_friend_easy',
      title: 'ทำความรู้จักเพื่อนใหม่',
      missionTitleTh: 'ทำความรู้จักเพื่อนใหม่',
      scenarioTh:
          'คุณกำลังเดินเล่นในสวนสาธารณะ มีเพื่อนชายคนหนึ่งยิ้มแล้วทักทายคุณ นี่เป็นโอกาสดีในการทำความรู้จักเพื่อนใหม่ และฝึกบทสนทนาภาษาอังกฤษครั้งแรก',
      goalsTh: const [
        'แนะนำตัวเอง',
        'ตอบคำถามง่ายๆ เกี่ยวกับตัวเอง',
        'ทำความรู้จักเพื่อนใหม่',
      ],
      goalsEn: const [
        'Introduce yourself',
        'Answer simple questions about yourself',
        'Get to know your new friend',
      ],
      successCriteria: const [
        'introduced_self',
        'answered_about_self',
        'got_to_know_friend',
      ],
      missionNumber: 1,
    ),
    'join_english_club_easy': _stub(
      simulationId: 'join_english_club_easy',
      title: 'เข้าร่วมคลับภาษาอังกฤษ',
      missionTitleTh: 'เข้าร่วมคลับภาษาอังกฤษ',
      scenarioTh:
          'คุณไปงานปฐมนิเทศของคลับภาษาอังกฤษ และต้องแนะนำตัวกับสมาชิกคนอื่นๆ',
      goalsTh: const [
        'แนะนำตัวเองให้คลับ',
        'พูดเกี่ยวกับตัวเอง',
        'ถามคำถามเกี่ยวกับคลับ',
      ],
      goalsEn: const [
        'Introduce yourself to the club',
        'Talk about yourself.',
        'Ask a question about the club',
      ],
      successCriteria: const [
        'introduced_self',
        'talked_about_self',
        'asked_about_club',
      ],
      missionNumber: 3,
    ),
    'small_talk_easy': _stub(
      simulationId: 'small_talk_easy',
      title: 'คุยเรื่องตัวเอง',
      missionTitleTh: 'คุยเรื่องตัวเอง',
      scenarioTh:
          'คุณเจอ Emma และคุยภาษาอังกฤษเรื่องตัวเอง ชีวิตประจำวัน บ้าน และงานหรือโรงเรียน',
      goalsTh: const [
        'แนะนำตัว',
        'เล่าเรื่องชีวิตประจำวัน',
        'เล่าเรื่องบ้าน',
        'เล่าเรื่องงานหรือโรงเรียน',
      ],
      goalsEn: const [
        'Introduce yourself',
        'Talk about your daily life',
        'Talk about your home',
        'Talk about work or school',
      ],
      successCriteria: const [
        'introduced_self',
        'talked_about_daily_life',
        'talked_about_home',
        'talked_about_work_or_school',
      ],
      missionNumber: 2,
    ),
    'talk_about_trip_easy': _stub(
      simulationId: 'talk_about_trip_easy',
      title: 'เล่าเรื่องทริป',
      missionTitleTh: 'เล่าเรื่องทริปของคุณ',
      scenarioTh:
          'คุณเพิ่งกลับจากทริป เพื่อนอยากรู้ว่าคุณไปไหนมา ทำอะไรบ้าง และทริปเป็นอย่างไร นี่เป็นโอกาสให้คุณเล่าเรื่องทริปและฝึกพูดภาษาอังกฤษกับเพื่อน',
      goalsTh: const [
        'บอกว่าไปที่ไหน',
        'เล่าว่าทำอะไร',
        'บอกความรู้สึกเกี่ยวกับทริป',
        'ตอบคำถามเพื่อนให้จบการสนทนา',
      ],
      goalsEn: const [
        'Say where you went',
        'Talk about what you did',
        'Share how you felt about the trip',
        "Answer your friend's questions to wrap up",
      ],
      successCriteria: const [
        'said_where_went',
        'talked_about_activities',
        'shared_feelings',
        'answered_friend_questions',
      ],
      missionNumber: 4,
    ),
    'catch_up_old_friend_easy': _stub(
      simulationId: 'catch_up_old_friend_easy',
      title: 'เจอเพื่อนเก่า',
      missionTitleTh: 'คุยกับเพื่อนเก่าที่ไม่ได้เจอนาน',
      scenarioTh:
          'คุณบังเอิญเจอเพื่อนเก่าที่ไม่ได้เจอกันมานาน เพื่อนชวนคุยถึงเรื่องสมัยเรียนและสิ่งที่เคยทำด้วยกัน คุณมีโอกาสเล่าความทรงจำเก่า ๆ และถามไถ่เพื่อนกลับ',
      goalsTh: const [
        'เล่าว่าช่วงที่ผ่านมาเป็นอย่างไร',
        'เล่าว่าสมัยเรียนเคยทำอะไร',
        'บอกสิ่งที่ชอบ/ไม่ชอบในตอนนั้น',
        'ถามเพื่อนกลับ',
      ],
      goalsEn: const [
        'Talk about how life has been lately',
        'Share what you did in school',
        'Say what you liked or disliked back then',
        'Ask your friend questions back',
      ],
      successCriteria: const [
        'talked_about_recent_life',
        'shared_school_memories',
        'shared_likes_dislikes',
        'asked_friend_back',
      ],
      missionNumber: 5,
    ),
    'explain_what_happened_easy': _stub(
      simulationId: 'explain_what_happened_easy',
      title: 'อธิบายเรื่องที่เกิดขึ้น',
      missionTitleTh: 'อธิบายว่าเกิดอะไรขึ้น',
      scenarioTh:
          'วันนี้คุณมาสายและมีเรื่องไม่คาดคิดเกิดขึ้นระหว่างทาง เพื่อนร่วมงานถามว่าเกิดอะไรขึ้น คุณต้องอธิบายว่าเกิดอะไรขึ้น ทำไมถึงมาสาย และบอกว่าคุณรู้สึกอย่างไร',
      goalsTh: const [
        'บอกว่าเกิดอะไรขึ้น',
        'อธิบายสาเหตุ',
        'บอกว่าคุณแก้ปัญหาอย่างไร',
        'บอกความรู้สึกตอนนั้น',
      ],
      goalsEn: const [
        'Say what happened',
        'Explain why',
        'Say how you fixed the problem',
        'Share how you felt',
      ],
      successCriteria: const [
        'explained_what_happened',
        'explained_cause',
        'explained_solution',
        'shared_feelings',
      ],
      missionNumber: 7,
    ),
    'what_were_you_doing_easy': _stub(
      simulationId: 'what_were_you_doing_easy',
      title: 'เมื่อคืนทำอะไรอยู่',
      missionTitleTh: 'เมื่อคืนคุณกำลังทำอะไรอยู่',
      scenarioTh:
          'เช้าวันนี้คุณกำลังคุยกับเพื่อนเรื่องเมื่อคืน ต่างคนต่างเล่าว่ากำลังทำอะไรอยู่ และเกิดอะไรขึ้นระหว่างนั้น',
      goalsTh: const [
        'ตอบว่าเมื่อคืนกำลังทำอะไร',
        'ถามว่าเพื่อนเมื่อคืนกำลังทำอะไร',
        'ถามว่าอีกคนกำลังทำอะไร',
        'ถามว่าเกิดอะไรขึ้น',
      ],
      goalsEn: const [
        'Say what you were doing last night',
        'Ask what your friend was doing last night',
        'Ask what someone else was doing',
        'Ask what happened',
      ],
      successCriteria: const [
        'said_what_doing',
        'asked_friend_doing',
        'asked_someone_else_doing',
        'asked_what_happened',
      ],
      missionNumber: 8,
    ),
  };

  static List<SimulationConfig> get allSimulations => _byId.values.toList();

  static List<VocabDrillWord> vocabDrillFor(String simulationId) =>
      _vocabDrill[simulationId] ?? const [];

  static const _vocabDrill = <String, List<VocabDrillWord>>{
    'coffee_order_easy': [
      VocabDrillWord(
          word: 'Latte', pronunciation: 'ลา-เท', meaningTh: 'กาแฟลาเต้'),
      VocabDrillWord(
          word: 'Espresso',
          pronunciation: 'เอส-เพรส-โซ',
          meaningTh: 'กาแฟเอสเพรสโซ'),
      VocabDrillWord(
          word: 'How much is it?',
          pronunciation: 'ฮาว-มัช-อิส-อิท',
          meaningTh: 'ราคาเท่าไหร่?'),
      VocabDrillWord(
          word: 'Receipt', pronunciation: 'ริ-ซีท', meaningTh: 'ใบเสร็จ'),
      VocabDrillWord(
          word: 'Thank you', pronunciation: 'แทงก์-ยู', meaningTh: 'ขอบคุณ'),
    ],
    'restaurant_order_easy': [
      VocabDrillWord(
          word: 'Appetizer',
          pronunciation: 'แอพ-พิ-ไท-เซอร์',
          meaningTh: 'อาหารเรียกน้ำย่อย'),
      VocabDrillWord(
          word: 'What do you recommend?',
          pronunciation: 'ว็อท-ดู-ยู-เรค-คะ-เมนด์',
          meaningTh: 'แนะนำอะไรดี?'),
      VocabDrillWord(
          word: 'Beverage',
          pronunciation: 'เบฟ-เวอ-ริจ',
          meaningTh: 'เครื่องดื่ม'),
      VocabDrillWord(
          word: 'Bill',
          pronunciation: 'บิล',
          meaningTh: 'บิล / ใบเสร็จค่าอาหาร'),
      VocabDrillWord(
          word: 'Allergic',
          pronunciation: 'อะ-เลอร์-จิก',
          meaningTh: 'แพ้ (อาหาร)'),
    ],
    'movie_tickets_easy': [
      VocabDrillWord(
          word: 'Showtime', pronunciation: 'โชว์-ไทม์', meaningTh: 'รอบฉาย'),
      VocabDrillWord(
          word: 'Subtitles',
          pronunciation: 'ซับ-ไท-เทิลส์',
          meaningTh: 'คำบรรยาย'),
      VocabDrillWord(word: 'Seat', pronunciation: 'ซีท', meaningTh: 'ที่นั่ง'),
      VocabDrillWord(
          word: 'Popcorn', pronunciation: 'พ็อป-คอร์น', meaningTh: 'ป็อปคอร์น'),
      VocabDrillWord(
          word: 'Screen', pronunciation: 'สกรีน', meaningTh: 'จอภาพยนตร์'),
    ],
    'hotel_checkin_easy': [
      VocabDrillWord(
          word: 'Reservation',
          pronunciation: 'เร-เซอร์-เว-ชั่น',
          meaningTh: 'การจองห้องพัก'),
      VocabDrillWord(
          word: 'Check-in', pronunciation: 'เช็ค-อิน', meaningTh: 'เช็กอิน'),
      VocabDrillWord(
          word: 'Lobby', pronunciation: 'ล็อบ-บี้', meaningTh: 'ล็อบบี้โรงแรม'),
      VocabDrillWord(
          word: 'Passport',
          pronunciation: 'พาส-พอร์ท',
          meaningTh: 'หนังสือเดินทาง'),
      VocabDrillWord(
          word: 'Key card',
          pronunciation: 'คีย์-การ์ด',
          meaningTh: 'คีย์การ์ด / กุญแจห้อง'),
    ],
    'taxi_ride_easy': [
      VocabDrillWord(
          word: 'Destination',
          pronunciation: 'เดส-ทิ-เน-ชั่น',
          meaningTh: 'จุดหมายปลายทาง'),
      VocabDrillWord(
          word: 'How long does it take?',
          pronunciation: 'ฮาว-ลอง-ดัส-อิท-เทค',
          meaningTh: 'ใช้เวลานานไหม?'),
      VocabDrillWord(
          word: 'Traffic',
          pronunciation: 'แทรฟ-ฟิก',
          meaningTh: 'รถติด / การจราจร'),
      VocabDrillWord(
          word: 'Fare', pronunciation: 'แฟร์', meaningTh: 'ค่าโดยสาร'),
      VocabDrillWord(
          word: 'Drop off',
          pronunciation: 'ดร็อป-ออฟ',
          meaningTh: 'จุดส่ง / ลงรถ'),
    ],
    'airport_checkin_easy': [
      VocabDrillWord(
          word: 'Boarding pass',
          pronunciation: 'บอร์-ดิ้ง-พาส',
          meaningTh: 'บัตรขึ้นเครื่อง'),
      VocabDrillWord(
          word: 'Luggage',
          pronunciation: 'ลัก-กิจ',
          meaningTh: 'กระเป๋าเดินทาง'),
      VocabDrillWord(
          word: 'Gate', pronunciation: 'เกท', meaningTh: 'ประตูขึ้นเครื่อง'),
      VocabDrillWord(
          word: 'Departure',
          pronunciation: 'ดิ-พาร์-เชอร์',
          meaningTh: 'ขาออก'),
      VocabDrillWord(
          word: 'Window seat',
          pronunciation: 'วิน-โดว์-ซีท',
          meaningTh: 'ที่นั่งริมหน้าต่าง'),
    ],
    'meet_client_easy': [
      VocabDrillWord(
          word: 'Pleasure',
          pronunciation: 'เพลช-เชอร์',
          meaningTh: 'ความยินดี'),
      VocabDrillWord(
          word: 'Proposal', pronunciation: 'โพร-โพ-ซัล', meaningTh: 'ข้อเสนอ'),
      VocabDrillWord(
          word: 'Budget', pronunciation: 'บัด-เจ็ท', meaningTh: 'งบประมาณ'),
      VocabDrillWord(
          word: 'Timeline',
          pronunciation: 'ไทม์-ไลน์',
          meaningTh: 'ไทม์ไลน์ / กำหนดการ'),
      VocabDrillWord(
          word: 'Follow up',
          pronunciation: 'ฟอล-โลว์-อัพ',
          meaningTh: 'ติดตามผล'),
    ],
    'business_meeting_easy': [
      VocabDrillWord(
          word: 'Schedule', pronunciation: 'สเก็ด-จูล', meaningTh: 'ตารางเวลา'),
      VocabDrillWord(
          word: 'Available',
          pronunciation: 'อะ-เว-ละ-เบิ้ล',
          meaningTh: 'ว่าง / สะดวก'),
      VocabDrillWord(
          word: 'Reschedule',
          pronunciation: 'รี-สเก็ด-จูล',
          meaningTh: 'เลื่อนนัด'),
      VocabDrillWord(
          word: 'Confirm', pronunciation: 'คอน-เฟิร์ม', meaningTh: 'ยืนยัน'),
      VocabDrillWord(
          word: 'Agenda',
          pronunciation: 'อะ-เจน-ด้า',
          meaningTh: 'วาระการประชุม'),
    ],
    'business_phone_easy': [
      VocabDrillWord(
          word: 'Update',
          pronunciation: 'อัพ-เดท',
          meaningTh: 'อัปเดต / แจ้งความคืบหน้า'),
      VocabDrillWord(
          word: 'Deadline', pronunciation: 'เด็ด-ไลน์', meaningTh: 'กำหนดส่ง'),
      VocabDrillWord(
          word: 'Progress',
          pronunciation: 'โพร-เกรส',
          meaningTh: 'ความคืบหน้า'),
      VocabDrillWord(
          word: 'Deliverable',
          pronunciation: 'ดิ-ลิ-เวอ-ระ-เบิ้ล',
          meaningTh: 'สิ่งที่ต้องส่งมอบ'),
      VocabDrillWord(
          word: 'Stakeholder',
          pronunciation: 'สเตก-โฮล-เดอร์',
          meaningTh: 'ผู้มีส่วนได้ส่วนเสีย'),
    ],
    'pharmacy_easy': [
      VocabDrillWord(
          word: 'Headache', pronunciation: 'เฮด-เอค', meaningTh: 'ปวดหัว'),
      VocabDrillWord(
          word: 'Fever', pronunciation: 'ฟี-เวอร์', meaningTh: 'มีไข้'),
      VocabDrillWord(
          word: 'Prescription',
          pronunciation: 'พรี-สคริป-ชั่น',
          meaningTh: 'ใบสั่งยา'),
      VocabDrillWord(
          word: 'Dosage',
          pronunciation: 'โด-เสจ',
          meaningTh: 'ขนาดยา / ปริมาณยา'),
      VocabDrillWord(
          word: 'Symptom', pronunciation: 'ซิมพ์-ทัม', meaningTh: 'อาการ'),
    ],
    'doctor_visit_easy': [
      VocabDrillWord(
          word: 'Appointment',
          pronunciation: 'อะ-พ้อยท์-เม้นท์',
          meaningTh: 'การนัดพบแพทย์'),
      VocabDrillWord(
          word: 'Diagnosis',
          pronunciation: 'ได-แอ็ก-โน-ซิส',
          meaningTh: 'การวินิจฉัย'),
      VocabDrillWord(
          word: 'Medicine', pronunciation: 'เมด-ดิ-ซิน', meaningTh: 'ยา'),
      VocabDrillWord(
          word: 'Sore throat', pronunciation: 'ซอร์-โธรท', meaningTh: 'เจ็บคอ'),
      VocabDrillWord(
          word: 'Treatment',
          pronunciation: 'ทรีท-เม้นท์',
          meaningTh: 'การรักษา'),
    ],
    'ask_help_easy': [
      VocabDrillWord(
          word: 'Emergency',
          pronunciation: 'อิ-เมอร์-เจน-ซี่',
          meaningTh: 'เหตุฉุกเฉิน'),
      VocabDrillWord(
          word: 'Ambulance',
          pronunciation: 'แอม-บิว-แลนซ์',
          meaningTh: 'รถพยาบาล'),
      VocabDrillWord(
          word: 'Police', pronunciation: 'โพ-ลีส', meaningTh: 'ตำรวจ'),
      VocabDrillWord(
          word: 'Stolen', pronunciation: 'สโต-เลน', meaningTh: 'ถูกขโมย'),
      VocabDrillWord(
          word: 'Embassy', pronunciation: 'เอ็ม-บะ-ซี่', meaningTh: 'สถานทูต'),
    ],
    'meet_new_friend_easy': [
      VocabDrillWord(
          word: 'Nice to meet you',
          pronunciation: 'ไนซ์-ทู-มีท-ยู',
          meaningTh: 'ยินดีที่ได้รู้จัก'),
      VocabDrillWord(
          word: 'Friend', pronunciation: 'เฟรนด์', meaningTh: 'เพื่อน'),
      VocabDrillWord(
          word: 'Park', pronunciation: 'พาร์ค', meaningTh: 'สวนสาธารณะ'),
      VocabDrillWord(
          word: 'Where are you from?',
          pronunciation: 'แวร์-อาร์-ยู-ฟรอม',
          meaningTh: 'คุณมาจากไหน?'),
      VocabDrillWord(
          word: 'What do you do?',
          pronunciation: 'ว็อท-ดู-ยู-ดู',
          meaningTh: 'คุณทำอาชีพอะไร / เรียนอะไร?'),
      VocabDrillWord(
          word: 'Hobby', pronunciation: 'ฮ็อบ-บี้', meaningTh: 'งานอดิเรก'),
    ],
    'join_english_club_easy': [
      VocabDrillWord(
          word: 'Club', pronunciation: 'คลับ', meaningTh: 'ชมรม / คลับ'),
      VocabDrillWord(
          word: 'Member', pronunciation: 'เมม-เบอร์', meaningTh: 'สมาชิก'),
      VocabDrillWord(
          word: 'Join', pronunciation: 'จอยน์', meaningTh: 'เข้าร่วม'),
      VocabDrillWord(
          word: 'Practice', pronunciation: 'แพรก-ทิส', meaningTh: 'ฝึกฝน'),
      VocabDrillWord(
          word: 'Welcome', pronunciation: 'เวล-คัม', meaningTh: 'ยินดีต้อนรับ'),
      VocabDrillWord(
          word: 'Improve',
          pronunciation: 'อิม-พรูฟ',
          meaningTh: 'พัฒนา / ทำให้ดีขึ้น'),
    ],
    'small_talk_easy': [
      VocabDrillWord(
          word: 'Wake up', pronunciation: 'เวค-อัพ', meaningTh: 'ตื่นนอน'),
      VocabDrillWord(
          word: 'Breakfast',
          pronunciation: 'เบรค-ฟาสต์',
          meaningTh: 'อาหารเช้า'),
      VocabDrillWord(
          word: 'Live', pronunciation: 'ลิฟ', meaningTh: 'อาศัยอยู่'),
      VocabDrillWord(word: 'Work', pronunciation: 'เวิร์ค', meaningTh: 'ทำงาน'),
      VocabDrillWord(
          word: 'Study', pronunciation: 'สตัด-ดี้', meaningTh: 'เรียน'),
      VocabDrillWord(
          word: 'Enjoy', pronunciation: 'เอ็น-จอย', meaningTh: 'สนุก / ชอบ'),
    ],
    'talk_about_trip_easy': [
      VocabDrillWord(
          word: 'Went', pronunciation: 'เวนท์', meaningTh: 'ไป (อดีตของ go)'),
      VocabDrillWord(
          word: 'Visited',
          pronunciation: 'วิ-ซิ-เทด',
          meaningTh: 'ไปเยี่ยม / ไปเที่ยว'),
      VocabDrillWord(
          word: 'Stayed', pronunciation: 'สเตด', meaningTh: 'พักอยู่'),
      VocabDrillWord(
          word: 'Had fun',
          pronunciation: 'แฮด-ฟัน',
          meaningTh: 'สนุก / มีความสุข'),
      VocabDrillWord(
          word: 'Photos', pronunciation: 'โฟ-โทส', meaningTh: 'รูปถ่าย'),
    ],
    'catch_up_old_friend_easy': [
      VocabDrillWord(
          word: 'Remember',
          pronunciation: 'รี-เมม-เบอร์',
          meaningTh: 'จำได้ / นึกถึง'),
      VocabDrillWord(
          word: 'Classmate',
          pronunciation: 'คลาส-เมท',
          meaningTh: 'เพื่อนร่วมชั้น'),
      VocabDrillWord(
          word: 'Used to', pronunciation: 'ยูส-ทู', meaningTh: 'เคย (ทำอะไร)'),
      VocabDrillWord(
          word: 'Favorite',
          pronunciation: 'เฟ-vor-อิท',
          meaningTh: 'ที่ชอบที่สุด'),
      VocabDrillWord(
          word: 'Long time no see',
          pronunciation: 'ลอง-ไทม์-โน-ซี',
          meaningTh: 'ไม่ได้เจอกันนานเลย'),
    ],
    'explain_what_happened_easy': [
      VocabDrillWord(word: 'Late', pronunciation: 'เลท', meaningTh: 'สาย'),
      VocabDrillWord(
          word: 'Because', pronunciation: 'บี-คอส', meaningTh: 'เพราะว่า'),
      VocabDrillWord(
          word: 'Traffic', pronunciation: 'แทรฟ-ฟิก', meaningTh: 'รถติด'),
      VocabDrillWord(
          word: 'Missed the bus',
          pronunciation: 'มิสท์-ดะ-บัส',
          meaningTh: 'พลาดรถเมล์'),
      VocabDrillWord(
          word: 'Stressed', pronunciation: 'สเตรสท', meaningTh: 'เครียด'),
    ],
    'what_were_you_doing_easy': [
      VocabDrillWord(
          word: 'Last night',
          pronunciation: 'ลาสท-ไนท์',
          meaningTh: 'เมื่อคืน'),
      VocabDrillWord(
          word: 'Was watching',
          pronunciation: 'วอส-วอช-ชิง',
          meaningTh: 'กำลังดู (อดีต)'),
      VocabDrillWord(
          word: 'Was cooking',
          pronunciation: 'วอส-คุ-กิง',
          meaningTh: 'กำลังทำอาหาร'),
      VocabDrillWord(
          word: 'When', pronunciation: 'เวน', meaningTh: 'เมื่อ / ตอนที่'),
      VocabDrillWord(
          word: 'What were you doing?',
          pronunciation: 'ว็อท-เวอร์-ยู-ดู-อิง',
          meaningTh: 'คุณกำลังทำอะไรอยู่?'),
    ],
  };

  static SimulationConfig? simulationFor(String simulationId) =>
      _byId[simulationId];

  static SimulationConfig enrich(SimulationConfig config) {
    final fallback = _byId[config.simulationId];
    if (fallback == null) return config;

    return SimulationConfig(
      simulationId: config.simulationId,
      title: config.title,
      missionNumber: config.missionNumber > 0
          ? config.missionNumber
          : fallback.missionNumber,
      missionTitleTh:
          _firstNonEmpty(config.missionTitleTh, fallback.missionTitleTh),
      scenarioTh: _firstNonEmpty(config.scenarioTh, fallback.scenarioTh),
      goalsTh: config.goalsTh.isNotEmpty ? config.goalsTh : fallback.goalsTh,
      goalsEn: config.goalsEn.isNotEmpty ? config.goalsEn : fallback.goalsEn,
      introGoalsTh: config.introGoalsTh,
      introGoalsEn: config.introGoalsEn,
      introGoalIndexes: config.introGoalIndexes,
      goalHints:
          config.goalHints.isNotEmpty ? config.goalHints : fallback.goalHints,
      goalExamples: config.goalExamples.isNotEmpty
          ? config.goalExamples
          : fallback.goalExamples,
      difficulty: config.difficulty,
      estimatedMinutes: config.estimatedMinutes,
      bananaCost: config.bananaCost,
      systemInstruction: config.systemInstruction,
      successCriteria: config.successCriteria.isNotEmpty
          ? config.successCriteria
          : fallback.successCriteria,
      maxTurns: config.maxTurns > 0 ? config.maxTurns : fallback.maxTurns,
      vocabDrill: config.vocabDrill.isNotEmpty
          ? config.vocabDrill
          : vocabDrillFor(config.simulationId),
    );
  }

  static String _firstNonEmpty(String primary, String fallback) {
    final trimmed = primary.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return fallback;
  }
}

extension SimulationConfigDisplay on SimulationConfig {
  SimulationConfig get withBriefing => SimulationBriefings.enrich(this);

  String get displayMissionTitle {
    final enriched = withBriefing;
    return enriched.missionTitleTh.isNotEmpty
        ? enriched.missionTitleTh
        : enriched.title;
  }

  String missionTitleFor(ContentLocale locale) {
    return ContentLocaleResolver.pickLocalized(
      th: displayMissionTitle,
      en: SimulationBriefings.englishMissionTitleFor(simulationId),
      locale: locale,
    );
  }

  String get displayScenario => withBriefing.scenarioTh;

  String scenarioFor(ContentLocale locale) {
    return ContentLocaleResolver.pickLocalized(
      th: displayScenario,
      en: SimulationBriefings.englishScenarioFor(simulationId),
      locale: locale,
    );
  }

  List<String> goalsFor(ContentLocale locale) {
    final enriched = withBriefing;
    return ContentLocaleResolver.pickGoals(
      goalsTh: enriched.goalsTh,
      goalsEn: enriched.goalsEn,
      locale: locale,
    );
  }

  /// Short goal list for the mission intro; falls back to the full checklist.
  List<String> introGoalsFor(ContentLocale locale) {
    if (introGoalsTh.isEmpty) return goalsFor(locale);
    return ContentLocaleResolver.pickGoals(
      goalsTh: introGoalsTh,
      goalsEn: introGoalsEn.isNotEmpty ? introGoalsEn : introGoalsTh,
      locale: locale,
    );
  }

  String? get bannerAsset => SimulationBriefings.bannerAssetFor(simulationId);

  String get bannerEmoji => SimulationBriefings.bannerEmojiFor(simulationId);

  String get displayEnglishTitle =>
      SimulationBriefings.englishTitleFor(simulationId);

  String get displayEnglishMissionTitle {
    final fromMission =
        SimulationBriefings.englishMissionTitleFor(simulationId).trim();
    if (fromMission.isNotEmpty) return fromMission;
    final en = displayEnglishTitle.replaceAll(RegExp(r'[()]'), '').trim();
    return en;
  }
}
