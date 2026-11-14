import '../../domain/entities/entities.dart';
import '../models/models.dart';

typedef MockSimulationReply = ({
  String aiResponse,
  String textTh,
  Map<String, bool> checkpoints,
});

class MockSimulationFlows {
  static final Map<String, String> sessionSimulationIds = {};
  static final Map<String, Map<String, bool>> sessionCheckpoints = {};

  static void registerSession({
    required String sessionId,
    required String simulationId,
    required Map<String, bool> checkpoints,
  }) {
    sessionSimulationIds[sessionId] = simulationId;
    sessionCheckpoints[sessionId] = Map<String, bool>.from(checkpoints);
  }

  static TurnExchangeResponseModel openingFor({
    required String simulationId,
    required Map<String, bool> checkpoints,
  }) {
    final opening = _openings[simulationId] ?? _openings['coffee_order_easy']!;
    return TurnExchangeResponseModel(
      aiResponse: opening.aiResponse,
      textTh: opening.textTh,
      isTaskComplete: false,
      updatedCheckpoints: checkpoints,
      feedbackHints: const FeedbackHints(),
      currentTurn: 0,
    );
  }

  static const _openings = <String, MockSimulationReply>{
    'coffee_order_easy': (
      aiResponse: 'Hi! What can I get started for you today?',
      textTh: 'สวัสดีครับ! วันนี้อยากสั่งอะไรดีครับ?',
      checkpoints: <String, bool>{},
    ),
    'business_meeting_easy': (
      aiResponse:
          "Hello, this is Alex from BrightPath. How can I help you today?",
      textTh: 'สวัสดีครับ ผมอเล็กซ์จาก BrightPath มีอะไรให้ช่วยไหมครับ?',
      checkpoints: <String, bool>{},
    ),
    'meet_client_easy': (
      aiResponse:
          "Hi, I'm Jordan from Northline Company. We're looking for an English training solution for our sales team. Nice to meet you.",
      textTh:
          'สวัสดีครับ ผมจอร์แดนจาก Northline Company เรากำลังมองหาโปรแกรมฝึกอังกฤษสำหรับทีมขายครับ ยินดีที่ได้พบครับ',
      checkpoints: <String, bool>{},
    ),
    'hotel_checkin_easy': (
      aiResponse:
          'Good evening! Welcome to the Grand London Hotel. How may I assist you?',
      textTh:
          'สวัสดีตอนเย็นครับ! ยินดีต้อนรับสู่ Grand London Hotel ให้ช่วยอะไรดีครับ?',
      checkpoints: <String, bool>{},
    ),
    'movie_tickets_easy': (
      aiResponse: 'Hi there! What movie would you like to see today?',
      textTh: 'สวัสดีครับ! วันนี้อยากดูหนังเรื่องอะไรดีครับ?',
      checkpoints: <String, bool>{},
    ),
    'pharmacy_easy': (
      aiResponse: 'Hello! How can I help you today?',
      textTh: 'สวัสดีครับ! วันนี้ให้ช่วยอะไรดีครับ?',
      checkpoints: <String, bool>{},
    ),
    'meet_new_friend_easy': (
      aiResponse: "Hi! I'm Max. Nice to meet you.",
      textTh: 'สวัสดีครับ! ผมชื่อแม็กซ์ ยินดีที่ได้รู้จักนะครับ',
      checkpoints: <String, bool>{},
    ),
    'join_english_club_easy': (
      aiResponse: "Hi! Welcome to our English club. I'm Leo.",
      textTh: 'สวัสดีครับ! ยินดีต้อนรับสู่คลับภาษาอังกฤษ ผมชื่อลีโอครับ',
      checkpoints: <String, bool>{},
    ),
    'small_talk_easy': (
      aiResponse: "Hi! I'm Emma.",
      textTh: 'สวัสดีค่ะ! ฉันชื่อเอ็มม่าค่ะ',
      checkpoints: <String, bool>{},
    ),
    'talk_about_trip_easy': (
      aiResponse: 'Hey! Welcome back! How was your trip?',
      textTh: 'เฮ้! กลับมาแล้วเหรอ! ทริปเป็นยังไงบ้าง?',
      checkpoints: <String, bool>{},
    ),
    'catch_up_old_friend_easy': (
      aiResponse: "Oh my gosh! Is that you? It's Alex! Long time no see!",
      textTh: 'โอ้โห! ใช่เธอไหมเนี่ย! ผม Alex เอง! ไม่ได้เจอกันนานเลย!',
      checkpoints: <String, bool>{},
    ),
    'explain_what_happened_easy': (
      aiResponse: "Hey, you're late! Is everything okay?",
      textTh: 'เฮ้ มาสายนะ! เป็นอะไรไหม?',
      checkpoints: <String, bool>{},
    ),
    'what_were_you_doing_easy': (
      aiResponse: 'Good morning! What were you doing last night?',
      textTh: 'อรุณสวัสดิ์! เมื่อคืนนายทำอะไรอยู่?',
      checkpoints: <String, bool>{},
    ),
  };

  static List<MockSimulationReply> repliesFor(String simulationId) {
    return _replies[simulationId] ?? _replies['coffee_order_easy']!;
  }

  static const _replies = <String, List<MockSimulationReply>>{
    'coffee_order_easy': [
      (
        aiResponse: 'Sure! Anything else?',
        textTh: 'ได้เลยครับ! อยากได้อะไรเพิ่มไหมครับ?',
        checkpoints: {'ordered_drink': true},
      ),
      (
        aiResponse: "It's \$5.50. Cash or card?",
        textTh: 'ราคา \$5.50 ครับ จ่ายเงินสดหรือบัตรครับ?',
        checkpoints: {'asked_price': true},
      ),
      (
        aiResponse:
            'Card, got it! Payment completed. Here is your latte! Enjoy your day!',
        textTh:
            'บัตรครับ! ชำระเงินเรียบร้อย นี่ลาเต้ของคุณครับ ขอให้มีวันที่ดีนะครับ!',
        checkpoints: {'payment_completed': true},
      ),
    ],
    'business_meeting_easy': [
      (
        aiResponse: 'Sure! What would you like to discuss in this meeting?',
        textTh: 'ได้เลยครับ! อยากคุยเรื่องอะไรในการประชุมนี้ครับ?',
        checkpoints: {'stated_meeting_purpose': true},
      ),
      (
        aiResponse:
            'Sounds good. When are you available? Please suggest a day and time.',
        textTh:
            'เข้าใจครับ แล้วคุณสะดวกเมื่อไหร่บ้างครับ? ลองเสนอวันและเวลามาได้เลย',
        checkpoints: {'proposed_date_time': true},
      ),
      (
        aiResponse:
            'Tuesday at 10 AM works for me. Can you confirm that before we hang up?',
        textTh:
            'วันอังคาร 10 โมงเช้าโอเคครับ ช่วยยืนยันอีกครั้งก่อนวางสายได้ไหมครับ?',
        checkpoints: <String, bool>{},
      ),
      (
        aiResponse:
            'Perfect! We are confirmed for Tuesday at 10 AM. Talk to you then!',
        textTh: 'เยี่ยมเลยครับ! ยืนยันนัดวันอังคาร 10 โมงเช้า แล้วเจอกันครับ!',
        checkpoints: {'confirmed_schedule': true},
      ),
    ],
    'hotel_checkin_easy': [
      (
        aiResponse:
            'Of course! May I have your name and reservation details, please?',
        textTh: 'ได้เลยครับ! ขอชื่อและรายละเอียดการจองหน่อยครับ',
        checkpoints: {'checked_in': true},
      ),
      (
        aiResponse:
            'Thank you! Your booking is confirmed. I will prepare your room key.',
        textTh: 'ขอบคุณครับ! ยืนยันการจองแล้ว เดี๋ยวเตรียมคีย์การ์ดให้ครับ',
        checkpoints: {'confirmed_booking': true},
      ),
      (
        aiResponse: 'Here is your key card. Enjoy your stay!',
        textTh: 'นี่คีย์การ์ดครับ ขอให้พักผ่อนสบายนะครับ!',
        checkpoints: {'received_room_key': true},
      ),
    ],
    'movie_tickets_easy': [
      (
        aiResponse: 'Great pick! Which showtime would you like for that movie?',
        textTh: 'เลือกได้ดีมากครับ! อยากดูรอบไหนครับ?',
        checkpoints: {'stated_movie_showtime': true},
      ),
      (
        aiResponse:
            'How many tickets, and would you like center seats or front row?',
        textTh: 'ต้องการกี่ใบครับ และอยากนั่งตรงกลางหรือแถวหน้าครับ?',
        checkpoints: {'selected_tickets_seats': true},
      ),
      (
        aiResponse:
            'Two center seats, got it! Would you like popcorn or a drink?',
        textTh:
            'สองที่นั่งตรงกลางครับ! อยากเพิ่มป็อปคอร์นหรือเครื่องดื่มไหมครับ?',
        checkpoints: <String, bool>{},
      ),
      (
        aiResponse: 'One large popcorn and two sodas. Enjoy the movie!',
        textTh:
            'ป็อปคอร์นใหญ่หนึ่งและน้ำอัดลมสองแก้วครับ ขอให้สนุกกับหนังนะครับ!',
        checkpoints: {'chosen_snacks_drinks': true},
      ),
    ],
    'pharmacy_easy': [
      (
        aiResponse: 'Hello! I am here to help. How are you feeling today?',
        textTh: 'สวัสดีครับ! ผมพร้อมช่วยเหลือครับ วันนี้รู้สึกอย่างไรบ้างครับ?',
        checkpoints: {'greeted_pharmacist': true},
      ),
      (
        aiResponse: 'I see. Can you describe your symptoms in more detail?',
        textTh: 'เข้าใจครับ ช่วยอธิบายอาการเพิ่มเติมได้ไหมครับ?',
        checkpoints: {'described_symptoms': true},
      ),
      (
        aiResponse: 'I recommend this medicine. Take one tablet every 6 hours.',
        textTh: 'ผมแนะนำยานี้ครับ ทานครั้งละหนึ่งเม็ดทุก 6 ชั่วโมง',
        checkpoints: <String, bool>{},
      ),
      (
        aiResponse: 'Take it after meals with water. Feel better soon!',
        textTh: 'ทานหลังอาหารพร้อมน้ำครับ หวังว่าจะรู้สึกดีขึ้นเร็วๆ นะครับ!',
        checkpoints: {'asked_dosage_instructions': true},
      ),
    ],
    'talk_about_trip_easy': [
      (
        aiResponse: 'Nice! Where did you go?',
        textTh: 'เยี่ยมเลย! ไปที่ไหนมาบ้าง?',
        checkpoints: {'said_where_went': true},
      ),
      (
        aiResponse: 'Cool! What did you do there?',
        textTh: 'เจ๋ง! ที่นั่นทำอะไรบ้าง?',
        checkpoints: {'talked_about_activities': true},
      ),
      (
        aiResponse: 'How did the trip feel?',
        textTh: 'รู้สึกยังไงกับทริป?',
        checkpoints: {'shared_feelings': true},
      ),
      (
        aiResponse: 'Sounds amazing! Glad you are back!',
        textTh: 'ฟังดูสุดยอดเลย! ดีใจที่กลับมาแล้ว!',
        checkpoints: {'answered_friend_questions': true},
      ),
    ],
    'catch_up_old_friend_easy': [
      (
        aiResponse: 'Wow! How has life been lately?',
        textTh: 'ว้าว! ช่วงนี้เป็นไงบ้าง?',
        checkpoints: {'talked_about_recent_life': true},
      ),
      (
        aiResponse: 'Do you remember what we did in school?',
        textTh: 'จำได้ไหมว่าสมัยเรียนเราทำอะไรกัน?',
        checkpoints: {'shared_school_memories': true},
      ),
      (
        aiResponse: 'What did you like or dislike back then?',
        textTh: 'ตอนนั้นชอบหรือไม่ชอบอะไรบ้าง?',
        checkpoints: {'shared_likes_dislikes': true},
      ),
      (
        aiResponse: 'Great! Ask me anything you want!',
        textTh: 'ดีเลย! ถามอะไรก็ได้นะ!',
        checkpoints: {'asked_friend_back': true},
      ),
    ],
    'explain_what_happened_easy': [
      (
        aiResponse: 'Oh no! What happened?',
        textTh: 'โอ้ ไม่! เกิดอะไรขึ้น?',
        checkpoints: {'explained_what_happened': true},
      ),
      (
        aiResponse: 'Why did that happen?',
        textTh: 'แล้วทำไมถึงเป็นแบบนั้น?',
        checkpoints: {'explained_cause': true},
      ),
      (
        aiResponse: 'How did you fix it?',
        textTh: 'แล้วแก้ปัญหายังไง?',
        checkpoints: {'explained_solution': true},
      ),
      (
        aiResponse: 'That sounds stressful. Feel better now?',
        textTh: 'ฟังดูเครียดเลย ตอนนี้รู้สึกดีขึ้นไหม?',
        checkpoints: {'shared_feelings': true},
      ),
    ],
    'what_were_you_doing_easy': [
      (
        aiResponse: 'Oh, nice!',
        textTh: 'โอ้ ดีจัง!',
        checkpoints: {'said_what_doing': true},
      ),
      (
        aiResponse: 'I was cooking dinner.',
        textTh: 'ฉันกำลังทำอาหารเย็นอยู่',
        checkpoints: {'asked_friend_doing': true},
      ),
      (
        aiResponse: 'He was playing games.',
        textTh: 'เขากำลังเล่นเกมอยู่',
        checkpoints: {'asked_someone_else_doing': true},
      ),
      (
        aiResponse: 'The lights went out. What a night!',
        textTh: 'ไฟดับไปเลย คืนนี้วุ่นจัง!',
        checkpoints: {'asked_what_happened': true},
      ),
    ],
  };
}
