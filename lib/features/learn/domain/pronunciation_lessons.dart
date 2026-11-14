import '../../../domain/entities/entities.dart';
import 'basics_lessons.dart';
import 'lesson_briefings.dart';
import 'pronunciation_course.dart';
import 'pronunciation_phonics_drill.dart';

/// Flat pronunciation catalog + end-of-lesson drill word lists.
abstract final class PronunciationLessons {
  static const lessons = <BasicsLesson>[
    BasicsLesson(
      number: 1,
      id: 'pron_th_1',
      title: 'TH Sound (think)',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 2,
      id: 'pron_th_2',
      title: 'TH Sound (this)',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 3,
      id: 'pron_w_1',
      title: 'W Sound',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 4,
      id: 'pron_v_1',
      title: 'V Sound',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 5,
      id: 'pron_rl_1',
      title: 'R vs L',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 6,
      id: 'pron_end_t_1',
      title: 'Ending T',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 7,
      id: 'pron_end_d_1',
      title: 'Ending D',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 8,
      id: 'pron_review_1',
      title: 'Review Challenge',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 6,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 9,
      id: 'pron_no_add_1',
      title: "Don't Add Sounds",
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 10,
      id: 'pron_end_l_1',
      title: 'Ending L Sounds',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 11,
      id: 'pron_no_drop_1',
      title: "Don't Drop Sounds",
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 12,
      id: 'pron_final_s_1',
      title: 'Final S Sounds',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 13,
      id: 'pron_tricky_1',
      title: 'Tricky Words',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 14,
      id: 'pron_silent_1',
      title: 'Silent Letters',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 15,
      id: 'pron_ed_1',
      title: 'ED Endings',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 16,
      id: 'pron_review_2',
      title: 'Review Challenge',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 6,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 17,
      id: 'pron_stress_1',
      title: 'Word Stress I',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 18,
      id: 'pron_stress_2',
      title: 'Word Stress II',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 19,
      id: 'pron_sent_stress_1',
      title: 'Sentence Stress',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 20,
      id: 'pron_weak_1',
      title: 'Weak Words',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 21,
      id: 'pron_rhythm_1',
      title: 'Rhythm',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 22,
      id: 'pron_review_3',
      title: 'Review Challenge',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 6,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 23,
      id: 'pron_link_1',
      title: 'Linking Sounds I',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 24,
      id: 'pron_link_2',
      title: 'Linking Sounds II',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 25,
      id: 'pron_reduce_1',
      title: 'Reductions',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 26,
      id: 'pron_natural_1',
      title: 'Natural Phrases',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 27,
      id: 'pron_flow_1',
      title: 'Everyday Flow',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 28,
      id: 'pron_review_4',
      title: 'Review Challenge',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 6,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 29,
      id: 'pron_short_i_1',
      title: 'Short vs Long I',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 30,
      id: 'pron_short_u_1',
      title: 'Short vs Long U',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 31,
      id: 'pron_e_a_1',
      title: 'E vs A',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 32,
      id: 'pron_o_1',
      title: 'O Sounds',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 33,
      id: 'pron_diph_1',
      title: 'Diphthongs',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 34,
      id: 'pron_review_5',
      title: 'Mixed Sound Challenge',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 6,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 35,
      id: 'fnd_v6_pron_catch_slowly',
      title: 'Catch It Slowly',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 36,
      id: 'fnd_v6_pron_be_contractions',
      title: "I'm / You're",
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 37,
      id: 'fnd_v6_pron_plural_s',
      title: 'Hear the Plural Ending',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 38,
      id: 'fnd_v6_pron_this_that',
      title: 'This or That?',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 39,
      id: 'fnd_v6_pron_five',
      title: 'Make Five Clear',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 40,
      id: 'fnd_v6_pron_teens_tens',
      title: 'Teens or Tens?',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 41,
      id: 'fnd_v6_pron_can_cant',
      title: 'Can or Can’t?',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 42,
      id: 'fnd_v6_pron_third_person_s',
      title: 'Final -s Counts',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 43,
      id: 'fnd_v6_pron_question_melody',
      title: 'Question Melody',
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
  ];

  static BasicsLesson? byId(String lessonId, {LessonProgress? progress}) {
    for (final lesson in lessons) {
      if (lesson.id != lessonId) continue;
      return _withStatus(lesson, progress);
    }
    final item = PronunciationCourse.itemById(lessonId);
    if (item == null) return null;
    return _withStatus(
      BasicsLesson(
        number: 0,
        id: item.id,
        title: item.titleEn,
        emoji: '🗣️',
        iconAsset: 'assets/images/learn/speaking.webp',
        estimatedMinutes: item.estimatedMinutes,
        status: BasicsLessonStatus.available,
      ),
      progress,
    );
  }

  static BasicsLesson? nextAfter(String lessonId, {LessonProgress? progress}) {
    final next = PronunciationCourse.nextPlayableAfter(lessonId);
    if (next == null) return null;
    return byId(next.id, progress: progress);
  }

  static BasicsLesson _withStatus(
      BasicsLesson lesson, LessonProgress? progress) {
    final status = PronunciationCourse.itemById(lesson.id);
    if (status == null) return lesson;
    final itemStatus =
        PronunciationCourse.itemStatus(status, progress: progress);
    return BasicsLesson(
      number: lesson.number,
      id: lesson.id,
      title: lesson.title,
      emoji: lesson.emoji,
      iconAsset: lesson.iconAsset,
      estimatedMinutes: lesson.estimatedMinutes,
      status: switch (itemStatus) {
        PronunciationItemStatus.completed => BasicsLessonStatus.completed,
        PronunciationItemStatus.inProgress => BasicsLessonStatus.inProgress,
        PronunciationItemStatus.notStarted => BasicsLessonStatus.available,
        PronunciationItemStatus.locked => BasicsLessonStatus.locked,
      },
    );
  }

  /// End-of-lesson TH drill words (10 per lesson).
  static List<VocabDrillWord> drillWordsFor(String lessonId) {
    final phonics = PronunciationPhonicsDrill.wordsFor(lessonId);
    if (phonics != null) return phonics;

    switch (lessonId) {
      case 'pron_th_1':
        return const [
          VocabDrillWord(
            word: 'think',
            pronunciation: 'ธิงค์',
            meaningTh: 'คิด',
          ),
          VocabDrillWord(
            word: 'thank',
            pronunciation: 'แธงค์',
            meaningTh: 'ขอบคุณ',
          ),
          VocabDrillWord(
            word: 'three',
            pronunciation: 'ทรี',
            meaningTh: 'สาม',
          ),
          VocabDrillWord(
            word: 'Thursday',
            pronunciation: 'เธิร์ส-เดย์',
            meaningTh: 'วันพฤหัสบดี',
          ),
          VocabDrillWord(
            word: 'thirty',
            pronunciation: 'เธิร์-ตี้',
            meaningTh: 'สามสิบ',
          ),
          VocabDrillWord(
            word: 'thousand',
            pronunciation: 'เธา-ซันด์',
            meaningTh: 'พัน',
          ),
          VocabDrillWord(
            word: 'throw',
            pronunciation: 'โธร',
            meaningTh: 'โยน',
          ),
          VocabDrillWord(
            word: 'thirsty',
            pronunciation: 'เธิร์ส-ตี้',
            meaningTh: 'กระหายน้ำ',
          ),
          VocabDrillWord(
            word: 'thick',
            pronunciation: 'ธิค',
            meaningTh: 'หนา',
          ),
          VocabDrillWord(
            word: 'thin',
            pronunciation: 'ธิน',
            meaningTh: 'บาง',
          ),
        ];
      case 'pron_th_2':
        return const [
          VocabDrillWord(word: 'this', pronunciation: 'ดิส', meaningTh: 'นี่'),
          VocabDrillWord(word: 'that', pronunciation: 'แดท', meaningTh: 'นั่น'),
          VocabDrillWord(
            word: 'they',
            pronunciation: 'เดย์',
            meaningTh: 'พวกเขา',
          ),
          VocabDrillWord(
            word: 'those',
            pronunciation: 'โดส',
            meaningTh: 'พวกนั้น',
          ),
          VocabDrillWord(
            word: 'there',
            pronunciation: 'แดร์',
            meaningTh: 'ที่นั่น',
          ),
          VocabDrillWord(
            word: 'then',
            pronunciation: 'เดน',
            meaningTh: 'จากนั้น',
          ),
          VocabDrillWord(
            word: 'them',
            pronunciation: 'เดม',
            meaningTh: 'พวกเขา (กรรม)',
          ),
          VocabDrillWord(
            word: 'mother',
            pronunciation: 'มา-เธอร์',
            meaningTh: 'แม่',
          ),
          VocabDrillWord(
            word: 'brother',
            pronunciation: 'บรา-เธอร์',
            meaningTh: 'พี่ชาย / น้องชาย',
          ),
          VocabDrillWord(
            word: 'weather',
            pronunciation: 'เว-เธอร์',
            meaningTh: 'สภาพอากาศ',
          ),
        ];
      case 'pron_w_1':
        return const [
          VocabDrillWord(word: 'we', pronunciation: 'วี', meaningTh: 'พวกเรา'),
          VocabDrillWord(
            word: 'water',
            pronunciation: 'วอ-เทอร์',
            meaningTh: 'น้ำ',
          ),
          VocabDrillWord(
            word: 'window',
            pronunciation: 'วิน-โดว์',
            meaningTh: 'หน้าต่าง',
          ),
          VocabDrillWord(
            word: 'work',
            pronunciation: 'เวิร์ค',
            meaningTh: 'ทำงาน',
          ),
          VocabDrillWord(
            word: 'want',
            pronunciation: 'ว้อนท์',
            meaningTh: 'ต้องการ',
          ),
          VocabDrillWord(
            word: 'week',
            pronunciation: 'วีค',
            meaningTh: 'สัปดาห์',
          ),
          VocabDrillWord(
            word: 'walk',
            pronunciation: 'วอล์ค',
            meaningTh: 'เดิน',
          ),
          VocabDrillWord(
            word: 'world',
            pronunciation: 'เวิลด์',
            meaningTh: 'โลก',
          ),
          VocabDrillWord(word: 'wait', pronunciation: 'เวท', meaningTh: 'รอ'),
          VocabDrillWord(
            word: 'warm',
            pronunciation: 'วอร์ม',
            meaningTh: 'อบอุ่น',
          ),
        ];
      case 'pron_v_1':
        return const [
          VocabDrillWord(
            word: 'very',
            pronunciation: 'เว-รี่',
            meaningTh: 'มาก',
          ),
          VocabDrillWord(
            word: 'voice',
            pronunciation: 'วอยซ์',
            meaningTh: 'เสียง',
          ),
          VocabDrillWord(
            word: 'visit',
            pronunciation: 'วิ-สิท',
            meaningTh: 'ไปเยี่ยม',
          ),
          VocabDrillWord(
            word: 'move',
            pronunciation: 'มูฟว์',
            meaningTh: 'เคลื่อนที่ / ย้าย',
          ),
          VocabDrillWord(
            word: 'love',
            pronunciation: 'เลิฟว์',
            meaningTh: 'รัก',
          ),
          VocabDrillWord(
              word: 'five', pronunciation: 'ไฟฟว์', meaningTh: 'ห้า'),
          VocabDrillWord(
            word: 'live',
            pronunciation: 'ลิฟว์',
            meaningTh: 'อาศัยอยู่',
          ),
          VocabDrillWord(
            word: 'video',
            pronunciation: 'วิ-ดี-โอ',
            meaningTh: 'วิดีโอ',
          ),
          VocabDrillWord(
            word: 'never',
            pronunciation: 'เน-เวอร์',
            meaningTh: 'ไม่เคย',
          ),
          VocabDrillWord(
            word: 'have',
            pronunciation: 'แฮฟว์',
            meaningTh: 'มี',
          ),
        ];
      case 'pron_rl_1':
        return const [
          VocabDrillWord(
            word: 'right',
            pronunciation: 'ไรท์',
            meaningTh: 'ถูกต้อง / ขวา',
          ),
          VocabDrillWord(
            word: 'light',
            pronunciation: 'ไลท์',
            meaningTh: 'แสง / ไฟ',
          ),
          VocabDrillWord(
            word: 'road',
            pronunciation: 'โรด',
            meaningTh: 'ถนน',
          ),
          VocabDrillWord(
            word: 'load',
            pronunciation: 'โลด',
            meaningTh: 'บรรทุก / โหลด',
          ),
          VocabDrillWord(
            word: 'really',
            pronunciation: 'เรียล-ลี่',
            meaningTh: 'จริง ๆ',
          ),
          VocabDrillWord(
            word: 'lily',
            pronunciation: 'ลิล-ลี่',
            meaningTh: 'ดอกลิลลี่',
          ),
          VocabDrillWord(word: 'rain', pronunciation: 'เรน', meaningTh: 'ฝน'),
          VocabDrillWord(
            word: 'lane',
            pronunciation: 'เลน',
            meaningTh: 'ช่องทางเดินรถ',
          ),
          VocabDrillWord(word: 'rock', pronunciation: 'ร็อค', meaningTh: 'หิน'),
          VocabDrillWord(
            word: 'lock',
            pronunciation: 'ล็อค',
            meaningTh: 'ล็อก / กุญแจ',
          ),
        ];
      case 'pron_end_t_1':
        return const [
          VocabDrillWord(word: 'cat', pronunciation: 'แคท', meaningTh: 'แมว'),
          VocabDrillWord(word: 'sit', pronunciation: 'ซิท', meaningTh: 'นั่ง'),
          VocabDrillWord(
            word: 'want',
            pronunciation: 'ว้อนท์',
            meaningTh: 'ต้องการ',
          ),
          VocabDrillWord(word: 'not', pronunciation: 'น็อท', meaningTh: 'ไม่'),
          VocabDrillWord(word: 'hot', pronunciation: 'ฮอท', meaningTh: 'ร้อน'),
          VocabDrillWord(word: 'eat', pronunciation: 'อีท', meaningTh: 'กิน'),
          VocabDrillWord(word: 'put', pronunciation: 'พุท', meaningTh: 'วาง'),
          VocabDrillWord(
            word: 'night',
            pronunciation: 'ไนท์',
            meaningTh: 'กลางคืน',
          ),
          VocabDrillWord(
            word: 'start',
            pronunciation: 'สตาร์ท',
            meaningTh: 'เริ่ม',
          ),
          VocabDrillWord(word: 'wait', pronunciation: 'เวท', meaningTh: 'รอ'),
        ];
      case 'pron_end_d_1':
        return const [
          VocabDrillWord(
            word: 'need',
            pronunciation: 'นีด',
            meaningTh: 'ต้องการ',
          ),
          VocabDrillWord(word: 'good', pronunciation: 'กู๊ด', meaningTh: 'ดี'),
          VocabDrillWord(
            word: 'friend',
            pronunciation: 'เฟรนด์',
            meaningTh: 'เพื่อน',
          ),
          VocabDrillWord(
            word: 'called',
            pronunciation: 'คอลด์',
            meaningTh: 'เรียก / โทร (อดีต)',
          ),
          VocabDrillWord(
            word: 'food',
            pronunciation: 'ฟู้ด',
            meaningTh: 'อาหาร',
          ),
          VocabDrillWord(
            word: 'red',
            pronunciation: 'เรด',
            meaningTh: 'สีแดง',
          ),
          VocabDrillWord(
            word: 'said',
            pronunciation: 'เซด',
            meaningTh: 'พูด (อดีต)',
          ),
          VocabDrillWord(
            word: 'told',
            pronunciation: 'โทลด์',
            meaningTh: 'บอก (อดีต)',
          ),
          VocabDrillWord(
            word: 'played',
            pronunciation: 'เพลด์',
            meaningTh: 'เล่น (อดีต)',
          ),
          VocabDrillWord(word: 'bed', pronunciation: 'เบด', meaningTh: 'เตียง'),
        ];
      case 'pron_review_1':
        return const [
          VocabDrillWord(
            word: 'think',
            pronunciation: 'ธิงค์',
            meaningTh: 'คิด',
          ),
          VocabDrillWord(word: 'this', pronunciation: 'ดิส', meaningTh: 'นี่'),
          VocabDrillWord(
            word: 'water',
            pronunciation: 'วอ-เทอร์',
            meaningTh: 'น้ำ',
          ),
          VocabDrillWord(
            word: 'work',
            pronunciation: 'เวิร์ค',
            meaningTh: 'ทำงาน',
          ),
          VocabDrillWord(
            word: 'very',
            pronunciation: 'เว-รี่',
            meaningTh: 'มาก',
          ),
          VocabDrillWord(
            word: 'voice',
            pronunciation: 'วอยซ์',
            meaningTh: 'เสียง',
          ),
          VocabDrillWord(
            word: 'right',
            pronunciation: 'ไรท์',
            meaningTh: 'ถูกต้อง / ขวา',
          ),
          VocabDrillWord(
            word: 'light',
            pronunciation: 'ไลท์',
            meaningTh: 'แสง / ไฟ',
          ),
          VocabDrillWord(word: 'cat', pronunciation: 'แคท', meaningTh: 'แมว'),
          VocabDrillWord(
            word: 'friend',
            pronunciation: 'เฟรนด์',
            meaningTh: 'เพื่อน',
          ),
        ];
      case 'pron_no_add_1':
        return const [
          VocabDrillWord(
              word: 'stop', pronunciation: 'สต๊อป', meaningTh: 'หยุด'),
          VocabDrillWord(
            word: 'school',
            pronunciation: 'สคูล',
            meaningTh: 'โรงเรียน',
          ),
          VocabDrillWord(
            word: 'spring',
            pronunciation: 'สปริง',
            meaningTh: 'ฤดูใบไม้ผลิ / สปริง',
          ),
          VocabDrillWord(
            word: 'start',
            pronunciation: 'สตาร์ท',
            meaningTh: 'เริ่ม',
          ),
          VocabDrillWord(
            word: 'speak',
            pronunciation: 'สปีค',
            meaningTh: 'พูด',
          ),
          VocabDrillWord(
            word: 'strong',
            pronunciation: 'สตรอง',
            meaningTh: 'แข็งแรง',
          ),
          VocabDrillWord(
            word: 'street',
            pronunciation: 'สตรีท',
            meaningTh: 'ถนน',
          ),
          VocabDrillWord(
            word: 'sky',
            pronunciation: 'สกาย',
            meaningTh: 'ท้องฟ้า',
          ),
          VocabDrillWord(
            word: 'sport',
            pronunciation: 'สปอร์ต',
            meaningTh: 'กีฬา',
          ),
          VocabDrillWord(
            word: 'smile',
            pronunciation: 'สไมล์',
            meaningTh: 'ยิ้ม',
          ),
        ];
      case 'pron_end_l_1':
        return const [
          VocabDrillWord(word: 'call', pronunciation: 'คอล', meaningTh: 'โทร'),
          VocabDrillWord(
            word: 'people',
            pronunciation: 'พี-เพิล',
            meaningTh: 'ผู้คน',
          ),
          VocabDrillWord(
            word: 'email',
            pronunciation: 'อี-เมล',
            meaningTh: 'อีเมล',
          ),
          VocabDrillWord(
            word: 'school',
            pronunciation: 'สคูล',
            meaningTh: 'โรงเรียน',
          ),
          VocabDrillWord(
              word: 'feel', pronunciation: 'ฟีล', meaningTh: 'รู้สึก'),
          VocabDrillWord(
            word: 'small',
            pronunciation: 'สมอล',
            meaningTh: 'เล็ก',
          ),
          VocabDrillWord(word: 'full', pronunciation: 'ฟูล', meaningTh: 'เต็ม'),
          VocabDrillWord(
            word: 'travel',
            pronunciation: 'แทร-เวล',
            meaningTh: 'ท่องเที่ยว',
          ),
          VocabDrillWord(
            word: 'simple',
            pronunciation: 'ซิม-เพิล',
            meaningTh: 'ง่าย',
          ),
          VocabDrillWord(
            word: 'hotel',
            pronunciation: 'โฮ-เทล',
            meaningTh: 'โรงแรม',
          ),
        ];
      case 'pron_no_drop_1':
        return const [
          VocabDrillWord(
            word: 'want',
            pronunciation: 'ว้อนท์',
            meaningTh: 'ต้องการ',
          ),
          VocabDrillWord(
            word: 'first',
            pronunciation: 'เฟิร์สท์',
            meaningTh: 'อันดับแรก',
          ),
          VocabDrillWord(
              word: 'next', pronunciation: 'เน็กซ์', meaningTh: 'ถัดไป'),
          VocabDrillWord(
              word: 'last', pronunciation: 'ลาสต์', meaningTh: 'สุดท้าย'),
          VocabDrillWord(
              word: 'best', pronunciation: 'เบสต์', meaningTh: 'ดีที่สุด'),
          VocabDrillWord(
              word: 'most', pronunciation: 'โมสต์', meaningTh: 'มากที่สุด'),
          VocabDrillWord(
              word: 'just', pronunciation: 'จัสต์', meaningTh: 'เพิ่ง / แค่'),
          VocabDrillWord(
              word: 'must', pronunciation: 'มัสต์', meaningTh: 'ต้อง'),
          VocabDrillWord(
              word: 'left', pronunciation: 'เลฟท์', meaningTh: 'ซ้าย / เหลือ'),
          VocabDrillWord(
              word: 'right', pronunciation: 'ไรท์', meaningTh: 'ขวา / ถูกต้อง'),
        ];
      case 'pron_final_s_1':
        return const [
          VocabDrillWord(
              word: 'books',
              pronunciation: 'บุ๊คส์',
              meaningTh: 'หนังสือ (พหูพจน์)'),
          VocabDrillWord(
              word: 'likes', pronunciation: 'ไลค์ส์', meaningTh: 'ชอบ'),
          VocabDrillWord(
              word: 'needs', pronunciation: 'นีดส์', meaningTh: 'ต้องการ'),
          VocabDrillWord(
              word: 'friends',
              pronunciation: 'เฟรนด์ส',
              meaningTh: 'เพื่อน (พหูพจน์)'),
          VocabDrillWord(
              word: 'works', pronunciation: 'เวิร์คส์', meaningTh: 'ทำงาน'),
          VocabDrillWord(
              word: 'days', pronunciation: 'เดย์ส', meaningTh: 'วัน (พหูพจน์)'),
          VocabDrillWord(
              word: 'makes', pronunciation: 'เมคส์', meaningTh: 'ทำ'),
          VocabDrillWord(word: 'goes', pronunciation: 'โกส์', meaningTh: 'ไป'),
          VocabDrillWord(
              word: 'bags',
              pronunciation: 'แบ็กส์',
              meaningTh: 'กระเป๋า (พหูพจน์)'),
          VocabDrillWord(
              word: 'cats', pronunciation: 'แคทส์', meaningTh: 'แมว (พหูพจน์)'),
        ];
      case 'pron_tricky_1':
        return const [
          VocabDrillWord(
            word: 'comfortable',
            pronunciation: 'คัมฟ์-เทอ-เบิล',
            meaningTh: 'สบาย',
          ),
          VocabDrillWord(
            word: 'vegetable',
            pronunciation: 'เวจ-ทะ-เบิล',
            meaningTh: 'ผัก',
          ),
          VocabDrillWord(
            word: 'chocolate',
            pronunciation: 'ช็อก-ลิท',
            meaningTh: 'ช็อกโกแลต',
          ),
          VocabDrillWord(
            word: 'interesting',
            pronunciation: 'อิน-ทริส-ติ้ง',
            meaningTh: 'น่าสนใจ',
          ),
          VocabDrillWord(
            word: 'different',
            pronunciation: 'ดิฟ-เรินท์',
            meaningTh: 'ต่างกัน',
          ),
          VocabDrillWord(
            word: 'family',
            pronunciation: 'แฟม-ลิ',
            meaningTh: 'ครอบครัว',
          ),
          VocabDrillWord(
            word: 'camera',
            pronunciation: 'แคม-ระ',
            meaningTh: 'กล้อง',
          ),
          VocabDrillWord(
            word: 'every',
            pronunciation: 'เอฟ-รี',
            meaningTh: 'ทุก',
          ),
          VocabDrillWord(
            word: 'business',
            pronunciation: 'บิซ-นิส',
            meaningTh: 'ธุรกิจ',
          ),
          VocabDrillWord(
            word: 'temperature',
            pronunciation: 'เทม-พะ-เจอร์',
            meaningTh: 'อุณหภูมิ',
          ),
        ];
      case 'pron_silent_1':
        return const [
          VocabDrillWord(
            word: 'Wednesday',
            pronunciation: 'เวนส์-เดย์',
            meaningTh: 'วันพุธ',
          ),
          VocabDrillWord(word: 'know', pronunciation: 'โนว์', meaningTh: 'รู้'),
          VocabDrillWord(
            word: 'listen',
            pronunciation: 'ลิ-เซิน',
            meaningTh: 'ฟัง',
          ),
          VocabDrillWord(
              word: 'write', pronunciation: 'ไรท์', meaningTh: 'เขียน'),
          VocabDrillWord(
              word: 'knife', pronunciation: 'ไนฟ์', meaningTh: 'มีด'),
          VocabDrillWord(
              word: 'hour', pronunciation: 'อาวร์', meaningTh: 'ชั่วโมง'),
          VocabDrillWord(
              word: 'talk', pronunciation: 'ทอล์ค', meaningTh: 'พูด'),
          VocabDrillWord(
              word: 'walk', pronunciation: 'วอล์ค', meaningTh: 'เดิน'),
          VocabDrillWord(
            word: 'island',
            pronunciation: 'ไอ-แลนด์',
            meaningTh: 'เกาะ',
          ),
          VocabDrillWord(
            word: 'answer',
            pronunciation: 'อัน-เซอร์',
            meaningTh: 'คำตอบ',
          ),
        ];
      case 'pron_ed_1':
        return const [
          VocabDrillWord(
            word: 'worked',
            pronunciation: 'เวิร์คท์',
            meaningTh: 'ทำงาน (อดีต)',
          ),
          VocabDrillWord(
            word: 'played',
            pronunciation: 'เพลด์',
            meaningTh: 'เล่น (อดีต)',
          ),
          VocabDrillWord(
            word: 'wanted',
            pronunciation: 'ว้อน-ทิด',
            meaningTh: 'ต้องการ (อดีต)',
          ),
          VocabDrillWord(
            word: 'liked',
            pronunciation: 'ไลค์ท์',
            meaningTh: 'ชอบ (อดีต)',
          ),
          VocabDrillWord(
            word: 'needed',
            pronunciation: 'นี-ดิด',
            meaningTh: 'ต้องการ (อดีต)',
          ),
          VocabDrillWord(
            word: 'called',
            pronunciation: 'คอลด์',
            meaningTh: 'เรียก (อดีต)',
          ),
          VocabDrillWord(
            word: 'asked',
            pronunciation: 'แอสค์ท์',
            meaningTh: 'ถาม (อดีต)',
          ),
          VocabDrillWord(
            word: 'lived',
            pronunciation: 'ลิฟว์ด',
            meaningTh: 'อาศัย (อดีต)',
          ),
          VocabDrillWord(
            word: 'started',
            pronunciation: 'สตาร์-ทิด',
            meaningTh: 'เริ่ม (อดีต)',
          ),
          VocabDrillWord(
            word: 'finished',
            pronunciation: 'ฟิน-นิชท์',
            meaningTh: 'จบ (อดีต)',
          ),
        ];
      case 'pron_review_2':
        return const [
          VocabDrillWord(
              word: 'stop', pronunciation: 'สต๊อป', meaningTh: 'หยุด'),
          VocabDrillWord(
            word: 'school',
            pronunciation: 'สคูล',
            meaningTh: 'โรงเรียน',
          ),
          VocabDrillWord(
            word: 'want',
            pronunciation: 'ว้อนท์',
            meaningTh: 'ต้องการ',
          ),
          VocabDrillWord(
              word: 'first', pronunciation: 'เฟิร์สท์', meaningTh: 'อันดับแรก'),
          VocabDrillWord(
              word: 'books',
              pronunciation: 'บุ๊คส์',
              meaningTh: 'หนังสือ (พหูพจน์)'),
          VocabDrillWord(
              word: 'likes', pronunciation: 'ไลค์ส์', meaningTh: 'ชอบ'),
          VocabDrillWord(
            word: 'comfortable',
            pronunciation: 'คัมฟ์-เทอ-เบิล',
            meaningTh: 'สบาย',
          ),
          VocabDrillWord(
            word: 'chocolate',
            pronunciation: 'ช็อก-ลิท',
            meaningTh: 'ช็อกโกแลต',
          ),
          VocabDrillWord(
            word: 'Wednesday',
            pronunciation: 'เวนส์-เดย์',
            meaningTh: 'วันพุธ',
          ),
          VocabDrillWord(word: 'know', pronunciation: 'โนว์', meaningTh: 'รู้'),
        ];
      case 'pron_stress_1':
        return const [
          VocabDrillWord(
              word: 'table', pronunciation: 'เท-เบิล', meaningTh: 'โต๊ะ'),
          VocabDrillWord(
              word: 'window', pronunciation: 'วิน-โดว์', meaningTh: 'หน้าต่าง'),
          VocabDrillWord(
              word: 'doctor', pronunciation: 'ด็อก-เตอร์', meaningTh: 'หมอ'),
          VocabDrillWord(
              word: 'teacher', pronunciation: 'ที-เชอร์', meaningTh: 'ครู'),
          VocabDrillWord(
              word: 'water', pronunciation: 'วอ-เทอร์', meaningTh: 'น้ำ'),
          VocabDrillWord(
              word: 'morning', pronunciation: 'มอร์-นิง', meaningTh: 'เช้า'),
          VocabDrillWord(
              word: 'happy', pronunciation: 'แฮป-ปี้', meaningTh: 'มีความสุข'),
          VocabDrillWord(
              word: 'coffee', pronunciation: 'คอฟ-ฟี่', meaningTh: 'กาแฟ'),
          VocabDrillWord(
              word: 'people', pronunciation: 'พี-เพิล', meaningTh: 'คน'),
          VocabDrillWord(
              word: 'family',
              pronunciation: 'แฟม-มิ-ลี่',
              meaningTh: 'ครอบครัว'),
        ];
      case 'pron_stress_2':
        return const [
          VocabDrillWord(
              word: 'hotel', pronunciation: 'โฮ-เทล', meaningTh: 'โรงแรม'),
          VocabDrillWord(
              word: 'guitar', pronunciation: 'กิ-ทาร์', meaningTh: 'กีตาร์'),
          VocabDrillWord(
              word: 'banana', pronunciation: 'บะ-นา-นา', meaningTh: 'กล้วย'),
          VocabDrillWord(
              word: 'today', pronunciation: 'ทู-เดย์', meaningTh: 'วันนี้'),
          VocabDrillWord(
              word: 'begin', pronunciation: 'บี-กิน', meaningTh: 'เริ่ม'),
          VocabDrillWord(
              word: 'about', pronunciation: 'อะ-เบาท์', meaningTh: 'เกี่ยวกับ'),
          VocabDrillWord(
              word: 'again', pronunciation: 'อะ-เกน', meaningTh: 'อีกครั้ง'),
          VocabDrillWord(
              word: 'because', pronunciation: 'บี-คอซ', meaningTh: 'เพราะว่า'),
          VocabDrillWord(
              word: 'police', pronunciation: 'พอ-ลีส', meaningTh: 'ตำรวจ'),
          VocabDrillWord(
              word: 'machine',
              pronunciation: 'มะ-ชีน',
              meaningTh: 'เครื่องจักร'),
        ];
      case 'pron_sent_stress_1':
        return const [
          VocabDrillWord(
            word: 'i love coffee',
            pronunciation: 'ไอ เลิฟ คอฟฟี่',
            meaningTh: 'ฉันชอบกาแฟ',
          ),
          VocabDrillWord(
            word: 'i like pizza',
            pronunciation: 'ไอ ไลค์ พิซซ่า',
            meaningTh: 'ฉันชอบพิซซ่า',
          ),
          VocabDrillWord(
            word: 'she is happy',
            pronunciation: 'ชี อิส แฮปปี้',
            meaningTh: 'เธอมีความสุข',
          ),
          VocabDrillWord(
            word: 'we need water',
            pronunciation: 'วี นีด วอเทอร์',
            meaningTh: 'เราต้องการน้ำ',
          ),
          VocabDrillWord(
            word: 'he wants coffee',
            pronunciation: 'ฮี ว้อนส์ คอฟฟี่',
            meaningTh: 'เขาอยากได้กาแฟ',
          ),
          VocabDrillWord(
            word: 'i love music',
            pronunciation: 'ไอ เลิฟ มิวสิค',
            meaningTh: 'ฉันชอบดนตรี',
          ),
          VocabDrillWord(
            word: 'they like football',
            pronunciation: 'เดย์ ไลค์ ฟุตบอล',
            meaningTh: 'พวกเขาชอบฟุตบอล',
          ),
          VocabDrillWord(
            word: 'she needs help',
            pronunciation: 'ชี นีดส์ เฮลป์',
            meaningTh: 'เธอต้องการความช่วยเหลือ',
          ),
          VocabDrillWord(
            word: 'we play games',
            pronunciation: 'วี เพลย์ เกมส์',
            meaningTh: 'เราเล่นเกม',
          ),
          VocabDrillWord(
            word: 'i want pizza',
            pronunciation: 'ไอ ว้อนท์ พิซซ่า',
            meaningTh: 'ฉันอยากได้พิซซ่า',
          ),
        ];
      case 'pron_weak_1':
        return const [
          VocabDrillWord(
            word: 'i can swim',
            pronunciation: 'ไอ แคน สวิม',
            meaningTh: 'ฉันว่ายน้ำได้',
          ),
          VocabDrillWord(
            word: 'i want to go',
            pronunciation: 'ไอ ว้อนท์ ทู โก',
            meaningTh: 'ฉันอยากไป',
          ),
          VocabDrillWord(
            word: 'i have a dog',
            pronunciation: 'ไอ แฮฟ อะ ด็อก',
            meaningTh: 'ฉันมีหมา',
          ),
          VocabDrillWord(
            word: 'i can cook',
            pronunciation: 'ไอ แคน คุก',
            meaningTh: 'ฉันทำอาหารได้',
          ),
          VocabDrillWord(
            word: 'i need to rest',
            pronunciation: 'ไอ นีด ทู เรสท์',
            meaningTh: 'ฉันต้องพัก',
          ),
          VocabDrillWord(
            word: 'i have a book',
            pronunciation: 'ไอ แฮฟ อะ บุ๊ค',
            meaningTh: 'ฉันมีหนังสือ',
          ),
          VocabDrillWord(
            word: 'she can help',
            pronunciation: 'ชี แคน เฮลป์',
            meaningTh: 'เธอช่วยได้',
          ),
          VocabDrillWord(
            word: 'we want to eat',
            pronunciation: 'วี ว้อนท์ ทู อีท',
            meaningTh: 'เราอยากกิน',
          ),
          VocabDrillWord(
            word: 'he has a car',
            pronunciation: 'ฮี แฮส อะ คาร์',
            meaningTh: 'เขามีรถ',
          ),
          VocabDrillWord(
            word: 'i like to read',
            pronunciation: 'ไอ ไลค์ ทู รีด',
            meaningTh: 'ฉันชอบอ่าน',
          ),
        ];
      case 'pron_rhythm_1':
        return const [
          VocabDrillWord(
            word: 'i love coffee',
            pronunciation: 'ไอ เลิฟ คอฟฟี่',
            meaningTh: 'ฉันชอบกาแฟ',
          ),
          VocabDrillWord(
            word: 'she likes pizza',
            pronunciation: 'ชี ไลค์ส พิซซ่า',
            meaningTh: 'เธอชอบพิซซ่า',
          ),
          VocabDrillWord(
            word: 'we play football',
            pronunciation: 'วี เพลย์ ฟุตบอล',
            meaningTh: 'เราเล่นฟุตบอล',
          ),
          VocabDrillWord(
            word: 'he drinks water',
            pronunciation: 'ฮี ดริ้งค์ส วอเทอร์',
            meaningTh: 'เขาดื่มน้ำ',
          ),
          VocabDrillWord(
            word: 'they watch movies',
            pronunciation: 'เดย์ วอช มูฟวีส์',
            meaningTh: 'พวกเขาดูหนัง',
          ),
          VocabDrillWord(
            word: 'i need coffee',
            pronunciation: 'ไอ นีด คอฟฟี่',
            meaningTh: 'ฉันต้องการกาแฟ',
          ),
          VocabDrillWord(
            word: 'we like music',
            pronunciation: 'วี ไลค์ มิวสิค',
            meaningTh: 'เราชอบดนตรี',
          ),
          VocabDrillWord(
            word: 'she buys apples',
            pronunciation: 'ชี บายส์ แอปเปิลส์',
            meaningTh: 'เธอซื้อแอปเปิล',
          ),
          VocabDrillWord(
            word: 'he plays games',
            pronunciation: 'ฮี เพลย์ส เกมส์',
            meaningTh: 'เขาเล่นเกม',
          ),
          VocabDrillWord(
            word: 'i cook dinner',
            pronunciation: 'ไอ คุก ดินเนอร์',
            meaningTh: 'ฉันทำอาหารเย็น',
          ),
        ];
      case 'pron_review_3':
        return const [
          VocabDrillWord(
              word: 'table', pronunciation: 'เท-เบิล', meaningTh: 'โต๊ะ'),
          VocabDrillWord(
              word: 'hotel', pronunciation: 'โฮ-เทล', meaningTh: 'โรงแรม'),
          VocabDrillWord(
              word: 'banana', pronunciation: 'บะ-นา-นา', meaningTh: 'กล้วย'),
          VocabDrillWord(
            word: 'i love coffee',
            pronunciation: 'ไอ เลิฟ คอฟฟี่',
            meaningTh: 'ฉันชอบกาแฟ',
          ),
          VocabDrillWord(
            word: 'i like pizza',
            pronunciation: 'ไอ ไลค์ พิซซ่า',
            meaningTh: 'ฉันชอบพิซซ่า',
          ),
          VocabDrillWord(
            word: 'i can swim',
            pronunciation: 'ไอ แคน สวิม',
            meaningTh: 'ฉันว่ายน้ำได้',
          ),
          VocabDrillWord(
            word: 'i want to go',
            pronunciation: 'ไอ ว้อนท์ ทู โก',
            meaningTh: 'ฉันอยากไป',
          ),
          VocabDrillWord(
            word: 'we play football',
            pronunciation: 'วี เพลย์ ฟุตบอล',
            meaningTh: 'เราเล่นฟุตบอล',
          ),
          VocabDrillWord(
            word: 'she likes pizza',
            pronunciation: 'ชี ไลค์ส พิซซ่า',
            meaningTh: 'เธอชอบพิซซ่า',
          ),
          VocabDrillWord(
              word: 'guitar', pronunciation: 'กิ-ทาร์', meaningTh: 'กีตาร์'),
        ];
      case 'pron_link_1':
        return const [
          VocabDrillWord(
            word: 'pick it up',
            pronunciation: 'พิค อิท อัพ',
            meaningTh: 'เก็บขึ้นมา',
          ),
          VocabDrillWord(
            word: 'turn it on',
            pronunciation: 'เทิร์น อิท ออน',
            meaningTh: 'เปิดมัน',
          ),
          VocabDrillWord(
            word: 'take it easy',
            pronunciation: 'เทค อิท อีซี่',
            meaningTh: 'ใจเย็น ๆ',
          ),
          VocabDrillWord(
            word: 'look at it',
            pronunciation: 'ลุค แอท อิท',
            meaningTh: 'ดูมัน',
          ),
          VocabDrillWord(
            word: 'put it down',
            pronunciation: 'พุท อิท ดาวน์',
            meaningTh: 'วางลง',
          ),
          VocabDrillWord(
            word: 'check it out',
            pronunciation: 'เช็ค อิท เอาท์',
            meaningTh: 'ลองดู',
          ),
          VocabDrillWord(
            word: 'think about it',
            pronunciation: 'ธิงค์ อะเบาท์ อิท',
            meaningTh: 'คิดเกี่ยวกับมัน',
          ),
          VocabDrillWord(
            word: 'clean it up',
            pronunciation: 'คลีน อิท อัพ',
            meaningTh: 'เก็บกวาด',
          ),
          VocabDrillWord(
            word: 'turn it off',
            pronunciation: 'เทิร์น อิท ออฟ',
            meaningTh: 'ปิดมัน',
          ),
          VocabDrillWord(
            word: 'come on in',
            pronunciation: 'คัม ออน อิน',
            meaningTh: 'เข้ามาสิ',
          ),
        ];
      case 'pron_link_2':
        return const [
          VocabDrillWord(
            word: 'go out',
            pronunciation: 'โก เอาท์',
            meaningTh: 'ออกไป',
          ),
          VocabDrillWord(
            word: 'do it',
            pronunciation: 'ดู อิท',
            meaningTh: 'ทำมัน',
          ),
          VocabDrillWord(
            word: 'see it',
            pronunciation: 'ซี อิท',
            meaningTh: 'เห็นมัน',
          ),
          VocabDrillWord(
            word: 'try it',
            pronunciation: 'ทราย อิท',
            meaningTh: 'ลองมัน',
          ),
          VocabDrillWord(
            word: 'go away',
            pronunciation: 'โก อะเวย์',
            meaningTh: 'ไปให้พ้น',
          ),
          VocabDrillWord(
            word: 'say it',
            pronunciation: 'เซย์ อิท',
            meaningTh: 'พูดมัน',
          ),
          VocabDrillWord(
            word: 'be on time',
            pronunciation: 'บี ออน ไทม์',
            meaningTh: 'ตรงเวลา',
          ),
          VocabDrillWord(
            word: 'go over',
            pronunciation: 'โก โอเวอร์',
            meaningTh: 'ทบทวน / ไปดู',
          ),
          VocabDrillWord(
            word: 'see us',
            pronunciation: 'ซี อัส',
            meaningTh: 'เจอเรา',
          ),
          VocabDrillWord(
            word: 'do everything',
            pronunciation: 'ดู เอฟรี่ธิง',
            meaningTh: 'ทำทุกอย่าง',
          ),
        ];
      case 'pron_reduce_1':
        return const [
          VocabDrillWord(
            word: 'gonna',
            pronunciation: 'กอนน่า',
            meaningTh: 'จะ (going to)',
          ),
          VocabDrillWord(
            word: 'wanna',
            pronunciation: 'วอนน่า',
            meaningTh: 'อยาก (want to)',
          ),
          VocabDrillWord(
            word: 'gotta',
            pronunciation: 'ก็อตต้า',
            meaningTh: 'ต้อง (got to)',
          ),
          VocabDrillWord(
            word: 'gonna go',
            pronunciation: 'กอนน่า โก',
            meaningTh: 'จะไป',
          ),
          VocabDrillWord(
            word: 'wanna eat',
            pronunciation: 'วอนน่า อีท',
            meaningTh: 'อยากกิน',
          ),
          VocabDrillWord(
            word: 'gotta go',
            pronunciation: 'ก็อตต้า โก',
            meaningTh: 'ต้องไป',
          ),
          VocabDrillWord(
            word: 'gonna try',
            pronunciation: 'กอนน่า ทราย',
            meaningTh: 'จะลอง',
          ),
          VocabDrillWord(
            word: 'wanna see',
            pronunciation: 'วอนน่า ซี',
            meaningTh: 'อยากเห็น',
          ),
          VocabDrillWord(
            word: 'gotta work',
            pronunciation: 'ก็อตต้า เวิร์ค',
            meaningTh: 'ต้องทำงาน',
          ),
          VocabDrillWord(
            word: 'gonna help',
            pronunciation: 'กอนน่า เฮลป์',
            meaningTh: 'จะช่วย',
          ),
        ];
      case 'pron_natural_1':
        return const [
          VocabDrillWord(
            word: "i don't know",
            pronunciation: 'ไอ โดนท์ โนว์',
            meaningTh: 'ฉันไม่รู้',
          ),
          VocabDrillWord(
            word: 'let me see',
            pronunciation: 'เล็ต มี ซี',
            meaningTh: 'ขอคิดก่อนนะ',
          ),
          VocabDrillWord(
            word: 'sounds good',
            pronunciation: 'ซาวนด์ส กู้ด',
            meaningTh: 'ดีเลย',
          ),
          VocabDrillWord(
            word: 'no problem',
            pronunciation: 'โนว์ พรอเบิลม',
            meaningTh: 'ไม่มีปัญหา',
          ),
          VocabDrillWord(
            word: 'of course',
            pronunciation: 'ออฟ คอร์ส',
            meaningTh: 'แน่นอน',
          ),
          VocabDrillWord(
            word: 'not really',
            pronunciation: 'น็อท เรียลลี่',
            meaningTh: 'ไม่ค่อยนะ',
          ),
          VocabDrillWord(
            word: 'maybe later',
            pronunciation: 'เมย์บี เลทเทอร์',
            meaningTh: 'ไว้ทีหลังก็ได้',
          ),
          VocabDrillWord(
            word: 'that works',
            pronunciation: 'แดท เวิร์คส์',
            meaningTh: 'โอเค / ใช้ได้',
          ),
          VocabDrillWord(
            word: 'i see',
            pronunciation: 'ไอ ซี',
            meaningTh: 'เข้าใจแล้ว',
          ),
          VocabDrillWord(
            word: 'all right',
            pronunciation: 'ออล ไรท์',
            meaningTh: 'ได้เลย',
          ),
        ];
      case 'pron_flow_1':
        return const [
          VocabDrillWord(
            word: 'can i have a coffee',
            pronunciation: 'แคน ไอ แฮฟ อะ คอฟฟี่',
            meaningTh: 'ขอแก้วกาแฟได้ไหม',
          ),
          VocabDrillWord(
            word: "i'd like some water",
            pronunciation: 'ไอ๊ด ไลค์ ซัม วอเทอร์',
            meaningTh: 'ขอน้ำหน่อย',
          ),
          VocabDrillWord(
            word: 'see you later',
            pronunciation: 'ซี ยู เลทเทอร์',
            meaningTh: 'แล้วเจอกัน',
          ),
          VocabDrillWord(
            word: 'how are you today',
            pronunciation: 'ฮาว อาร์ ยู ทูเดย์',
            meaningTh: 'วันนี้เป็นยังไงบ้าง',
          ),
          VocabDrillWord(
            word: 'can i help you',
            pronunciation: 'แคน ไอ เฮลป์ ยู',
            meaningTh: 'ช่วยอะไรได้ไหม',
          ),
          VocabDrillWord(
            word: 'where is the station',
            pronunciation: 'แวร์ อิส เดอะ สเตชั่น',
            meaningTh: 'สถานีอยู่ไหน',
          ),
          VocabDrillWord(
            word: "i'm ready to go",
            pronunciation: 'ไอ้ม เรดดี้ ทู โก',
            meaningTh: 'ฉันพร้อมแล้ว',
          ),
          VocabDrillWord(
            word: 'nice to meet you',
            pronunciation: 'ไนซ์ ทู มีท ยู',
            meaningTh: 'ยินดีที่ได้รู้จัก',
          ),
          VocabDrillWord(
            word: 'have a good day',
            pronunciation: 'แฮฟ อะ กู้ด เดย์',
            meaningTh: 'ขอให้เป็นวันที่ดี',
          ),
          VocabDrillWord(
            word: 'talk to you soon',
            pronunciation: 'ทอล์ค ทู ยู ซูน',
            meaningTh: 'คุยกันใหม่นะ',
          ),
        ];
      case 'pron_review_4':
        return const [
          VocabDrillWord(
            word: 'pick it up',
            pronunciation: 'พิค อิท อัพ',
            meaningTh: 'เก็บขึ้นมา',
          ),
          VocabDrillWord(
            word: 'gonna',
            pronunciation: 'กอนน่า',
            meaningTh: 'จะ (going to)',
          ),
          VocabDrillWord(
            word: "i don't know",
            pronunciation: 'ไอ โดนท์ โนว์',
            meaningTh: 'ฉันไม่รู้',
          ),
          VocabDrillWord(
            word: 'turn it on',
            pronunciation: 'เทิร์น อิท ออน',
            meaningTh: 'เปิดมัน',
          ),
          VocabDrillWord(
            word: 'wanna',
            pronunciation: 'วอนน่า',
            meaningTh: 'อยาก (want to)',
          ),
          VocabDrillWord(
            word: 'let me see',
            pronunciation: 'เล็ต มี ซี',
            meaningTh: 'ขอคิดก่อนนะ',
          ),
          VocabDrillWord(
            word: 'go out',
            pronunciation: 'โก เอาท์',
            meaningTh: 'ออกไป',
          ),
          VocabDrillWord(
            word: 'gotta',
            pronunciation: 'ก็อตต้า',
            meaningTh: 'ต้อง (got to)',
          ),
          VocabDrillWord(
            word: 'sounds good',
            pronunciation: 'ซาวนด์ส กู้ด',
            meaningTh: 'ดีเลย',
          ),
          VocabDrillWord(
            word: 'see you later',
            pronunciation: 'ซี ยู เลทเทอร์',
            meaningTh: 'แล้วเจอกัน',
          ),
        ];
      case 'pron_short_i_1':
        return const [
          VocabDrillWord(word: 'ship', pronunciation: 'ชิพ', meaningTh: 'เรือ'),
          VocabDrillWord(word: 'sheep', pronunciation: 'ชีพ', meaningTh: 'แกะ'),
          VocabDrillWord(word: 'sit', pronunciation: 'ซิท', meaningTh: 'นั่ง'),
          VocabDrillWord(
              word: 'seat', pronunciation: 'ซีท', meaningTh: 'ที่นั่ง'),
          VocabDrillWord(
              word: 'bit', pronunciation: 'บิท', meaningTh: 'นิดหน่อย'),
          VocabDrillWord(
              word: 'beat', pronunciation: 'บีท', meaningTh: 'จังหวะ'),
          VocabDrillWord(word: 'fill', pronunciation: 'ฟิล', meaningTh: 'เติม'),
          VocabDrillWord(
              word: 'feel', pronunciation: 'ฟีล', meaningTh: 'รู้สึก'),
          VocabDrillWord(
              word: 'live', pronunciation: 'ลิฟ', meaningTh: 'อาศัย'),
          VocabDrillWord(
              word: 'leave', pronunciation: 'ลีฟ', meaningTh: 'ออกไป'),
        ];
      case 'pron_short_u_1':
        return const [
          VocabDrillWord(word: 'full', pronunciation: 'ฟูล', meaningTh: 'เต็ม'),
          VocabDrillWord(
              word: 'fool', pronunciation: 'ฟูล (ยาว)', meaningTh: 'คนโง่'),
          VocabDrillWord(word: 'pull', pronunciation: 'พูล', meaningTh: 'ดึง'),
          VocabDrillWord(
              word: 'pool',
              pronunciation: 'พูล (ยาว)',
              meaningTh: 'สระว่ายน้ำ'),
          VocabDrillWord(word: 'look', pronunciation: 'ลุค', meaningTh: 'มอง'),
          VocabDrillWord(
              word: 'luke', pronunciation: 'ลุค (ยาว)', meaningTh: 'ชื่อ Luke'),
          VocabDrillWord(
              word: 'could', pronunciation: 'คูด', meaningTh: 'สามารถ'),
          VocabDrillWord(
              word: 'cooled', pronunciation: 'คูด (ยาว)', meaningTh: 'เย็นลง'),
          VocabDrillWord(
              word: 'book', pronunciation: 'บุ๊ค', meaningTh: 'หนังสือ'),
          VocabDrillWord(
              word: 'boot', pronunciation: 'บูท', meaningTh: 'รองเท้าบูท'),
        ];
      case 'pron_e_a_1':
        return const [
          VocabDrillWord(
              word: 'pen', pronunciation: 'เพ็น', meaningTh: 'ปากกา'),
          VocabDrillWord(word: 'pan', pronunciation: 'แพน', meaningTh: 'กระทะ'),
          VocabDrillWord(word: 'bed', pronunciation: 'เบด', meaningTh: 'เตียง'),
          VocabDrillWord(word: 'bad', pronunciation: 'แบด', meaningTh: 'ไม่ดี'),
          VocabDrillWord(
              word: 'men', pronunciation: 'เม็น', meaningTh: 'ผู้ชาย'),
          VocabDrillWord(
              word: 'man', pronunciation: 'แมน', meaningTh: 'ผู้ชาย (คน)'),
          VocabDrillWord(
              word: 'said', pronunciation: 'เซด', meaningTh: 'พูดแล้ว'),
          VocabDrillWord(word: 'sad', pronunciation: 'แซด', meaningTh: 'เศร้า'),
          VocabDrillWord(word: 'head', pronunciation: 'เฮด', meaningTh: 'หัว'),
          VocabDrillWord(word: 'had', pronunciation: 'แฮด', meaningTh: 'เคยมี'),
        ];
      case 'pron_o_1':
        return const [
          VocabDrillWord(word: 'not', pronunciation: 'น็อท', meaningTh: 'ไม่'),
          VocabDrillWord(word: 'note', pronunciation: 'โนท', meaningTh: 'โน้ต'),
          VocabDrillWord(
              word: 'hop', pronunciation: 'ฮ็อป', meaningTh: 'กระโดด'),
          VocabDrillWord(word: 'hope', pronunciation: 'โฮป', meaningTh: 'หวัง'),
          VocabDrillWord(
              word: 'cot', pronunciation: 'คอท', meaningTh: 'เตียงเด็ก'),
          VocabDrillWord(
              word: 'coat', pronunciation: 'โคท', meaningTh: 'เสื้อโค้ท'),
          VocabDrillWord(word: 'rob', pronunciation: 'ร็อบ', meaningTh: 'ปล้น'),
          VocabDrillWord(
              word: 'robe', pronunciation: 'โรบ', meaningTh: 'เสื้อคลุม'),
          VocabDrillWord(word: 'got', pronunciation: 'ก็อท', meaningTh: 'ได้'),
          VocabDrillWord(word: 'goat', pronunciation: 'โกท', meaningTh: 'แพะ'),
        ];
      case 'pron_diph_1':
        return const [
          VocabDrillWord(word: 'day', pronunciation: 'เดย์', meaningTh: 'วัน'),
          VocabDrillWord(
              word: 'boy', pronunciation: 'บอย', meaningTh: 'เด็กชาย'),
          VocabDrillWord(
              word: 'now', pronunciation: 'นาว', meaningTh: 'ตอนนี้'),
          VocabDrillWord(
              word: 'face', pronunciation: 'เฟซ', meaningTh: 'ใบหน้า'),
          VocabDrillWord(
              word: 'choice', pronunciation: 'ชอยซ์', meaningTh: 'ทางเลือก'),
          VocabDrillWord(
              word: 'house', pronunciation: 'เฮาส์', meaningTh: 'บ้าน'),
          VocabDrillWord(
              word: 'play', pronunciation: 'เพลย์', meaningTh: 'เล่น'),
          VocabDrillWord(
              word: 'toy', pronunciation: 'ทอย', meaningTh: 'ของเล่น'),
          VocabDrillWord(
              word: 'how', pronunciation: 'ฮาว', meaningTh: 'อย่างไร'),
          VocabDrillWord(word: 'make', pronunciation: 'เมค', meaningTh: 'ทำ'),
        ];
      case 'pron_review_5':
        return const [
          VocabDrillWord(word: 'ship', pronunciation: 'ชิพ', meaningTh: 'เรือ'),
          VocabDrillWord(word: 'sheep', pronunciation: 'ชีพ', meaningTh: 'แกะ'),
          VocabDrillWord(word: 'full', pronunciation: 'ฟูล', meaningTh: 'เต็ม'),
          VocabDrillWord(
              word: 'fool', pronunciation: 'ฟูล (ยาว)', meaningTh: 'คนโง่'),
          VocabDrillWord(
              word: 'pen', pronunciation: 'เพ็น', meaningTh: 'ปากกา'),
          VocabDrillWord(word: 'pan', pronunciation: 'แพน', meaningTh: 'กระทะ'),
          VocabDrillWord(word: 'not', pronunciation: 'น็อท', meaningTh: 'ไม่'),
          VocabDrillWord(word: 'note', pronunciation: 'โนท', meaningTh: 'โน้ต'),
          VocabDrillWord(word: 'sit', pronunciation: 'ซิท', meaningTh: 'นั่ง'),
          VocabDrillWord(
              word: 'seat', pronunciation: 'ซีท', meaningTh: 'ที่นั่ง'),
        ];
      case 'fnd_v6_pron_catch_slowly':
        return const [
          VocabDrillWord(
              word: 'Please say that again',
              pronunciation: 'พลีซ เซย์ แดท อะเกน',
              meaningTh: 'ช่วยพูดอีกครั้ง'),
          VocabDrillWord(
              word: 'Please speak slowly',
              pronunciation: 'พลีซ สปีค สโลว์ลี่',
              meaningTh: 'ช่วยพูดช้าๆ'),
          VocabDrillWord(
              word: 'I do not understand',
              pronunciation: 'ไอ ดู น็อท อันเดอร์สแตนด์',
              meaningTh: 'ฉันไม่เข้าใจ'),
          VocabDrillWord(
              word: 'again', pronunciation: 'อะเกน', meaningTh: 'อีกครั้ง'),
          VocabDrillWord(
              word: 'slowly', pronunciation: 'สโลว์ลี่', meaningTh: 'ช้าๆ'),
          VocabDrillWord(
              word: 'understand',
              pronunciation: 'อันเดอร์สแตนด์',
              meaningTh: 'เข้าใจ'),
          VocabDrillWord(
              word: 'Say that again',
              pronunciation: 'เซย์ แดท อะเกน',
              meaningTh: 'พูดอีกครั้ง'),
          VocabDrillWord(
              word: 'Speak slowly',
              pronunciation: 'สปีค สโลว์ลี่',
              meaningTh: 'พูดช้าๆ'),
          VocabDrillWord(
              word: 'Do not understand',
              pronunciation: 'ดู น็อท อันเดอร์สแตนด์',
              meaningTh: 'ไม่เข้าใจ'),
          VocabDrillWord(
              word: 'please', pronunciation: 'พลีซ', meaningTh: 'ได้โปรด'),
        ];
      case 'fnd_v6_pron_be_contractions':
        return const [
          VocabDrillWord(
              word: "I'm ready",
              pronunciation: 'ไอม์ เรดดี้',
              meaningTh: 'ฉันพร้อมแล้ว'),
          VocabDrillWord(
              word: "You're kind",
              pronunciation: 'ยูร์ ไคนด์',
              meaningTh: 'คุณใจดี'),
          VocabDrillWord(
              word: "He's here",
              pronunciation: 'ฮีส์ เฮียร์',
              meaningTh: 'เขาอยู่ที่นี่'),
          VocabDrillWord(
              word: "She's happy",
              pronunciation: 'ชีส์ แฮปปี้',
              meaningTh: 'เธอมีความสุข'),
          VocabDrillWord(
              word: "I'm", pronunciation: 'ไอม์', meaningTh: 'ฉันเป็น / ฉัน'),
          VocabDrillWord(
              word: "You're", pronunciation: 'ยูร์', meaningTh: 'คุณเป็น'),
          VocabDrillWord(
              word: "He's", pronunciation: 'ฮีส์', meaningTh: 'เขาเป็น'),
          VocabDrillWord(
              word: "She's", pronunciation: 'ชีส์', meaningTh: 'เธอเป็น'),
          VocabDrillWord(
              word: 'ready', pronunciation: 'เรดดี้', meaningTh: 'พร้อม'),
          VocabDrillWord(
              word: 'happy', pronunciation: 'แฮปปี้', meaningTh: 'มีความสุข'),
        ];
      case 'fnd_v6_pron_plural_s':
        return const [
          VocabDrillWord(
              word: 'books',
              pronunciation: 'บุ๊คส์',
              meaningTh: 'หนังสือ (หลายเล่ม)'),
          VocabDrillWord(
              word: 'bags',
              pronunciation: 'แบ็กซ์',
              meaningTh: 'กระเป๋า (หลายใบ)'),
          VocabDrillWord(
              word: 'buses',
              pronunciation: 'บัสซิส',
              meaningTh: 'รถเมล์ (หลายคัน)'),
          VocabDrillWord(
              word: 'book', pronunciation: 'บุ๊ค', meaningTh: 'หนังสือ'),
          VocabDrillWord(
              word: 'bag', pronunciation: 'แบ็ก', meaningTh: 'กระเป๋า'),
          VocabDrillWord(
              word: 'bus', pronunciation: 'บัส', meaningTh: 'รถเมล์'),
          VocabDrillWord(
              word: 'cats', pronunciation: 'แคทส์', meaningTh: 'แมว (หลายตัว)'),
          VocabDrillWord(
              word: 'dogs',
              pronunciation: 'ด็อกซ์',
              meaningTh: 'สุนัข (หลายตัว)'),
          VocabDrillWord(
              word: 'boxes',
              pronunciation: 'บ็อกซิส',
              meaningTh: 'กล่อง (หลายใบ)'),
          VocabDrillWord(
              word: 'friends',
              pronunciation: 'เฟรนด์ซ์',
              meaningTh: 'เพื่อน (หลายคน)'),
        ];
      case 'fnd_v6_pron_this_that':
        return const [
          VocabDrillWord(
              word: 'this', pronunciation: 'ดิส', meaningTh: 'นี่ / อันนี้'),
          VocabDrillWord(
              word: 'that', pronunciation: 'แดท', meaningTh: 'นั่น / อันนั้น'),
          VocabDrillWord(
              word: 'these', pronunciation: 'ดีซ', meaningTh: 'เหล่านี้'),
          VocabDrillWord(
              word: 'those', pronunciation: 'โดซ', meaningTh: 'เหล่านั้น'),
          VocabDrillWord(
              word: 'this one', pronunciation: 'ดิส วัน', meaningTh: 'อันนี้'),
          VocabDrillWord(
              word: 'that one', pronunciation: 'แดท วัน', meaningTh: 'อันนั้น'),
          VocabDrillWord(
              word: 'this bag',
              pronunciation: 'ดิส แบ็ก',
              meaningTh: 'กระเป๋านี้'),
          VocabDrillWord(
              word: 'that bag',
              pronunciation: 'แดท แบ็ก',
              meaningTh: 'กระเป๋านั้น'),
          VocabDrillWord(
              word: 'these books',
              pronunciation: 'ดีซ บุ๊คส์',
              meaningTh: 'หนังสือเหล่านี้'),
          VocabDrillWord(
              word: 'those books',
              pronunciation: 'โดซ บุ๊คส์',
              meaningTh: 'หนังสือเหล่านั้น'),
        ];
      case 'fnd_v6_pron_five':
        return const [
          VocabDrillWord(word: 'five', pronunciation: 'ไฟว์', meaningTh: 'ห้า'),
          VocabDrillWord(
              word: 'twenty-five',
              pronunciation: 'ทเวนตี้-ไฟว์',
              meaningTh: 'ยี่สิบห้า'),
          VocabDrillWord(
              word: 'five people',
              pronunciation: 'ไฟว์ พีเพิล',
              meaningTh: 'ห้าคน'),
          VocabDrillWord(
              word: 'five years old',
              pronunciation: 'ไฟว์ เยียร์ส โอลด์',
              meaningTh: 'อายุห้าขวบ'),
          VocabDrillWord(
              word: 'five minutes',
              pronunciation: 'ไฟว์ มินิทส์',
              meaningTh: 'ห้านาที'),
          VocabDrillWord(
              word: 'five dollars',
              pronunciation: 'ไฟว์ ดอลลาร์ส',
              meaningTh: 'ห้าดอลลาร์'),
          VocabDrillWord(word: 'give', pronunciation: 'กิฟ', meaningTh: 'ให้'),
          VocabDrillWord(word: 'have', pronunciation: 'แฮฟ', meaningTh: 'มี'),
          VocabDrillWord(word: 'love', pronunciation: 'เลิฟ', meaningTh: 'รัก'),
          VocabDrillWord(
              word: 'live', pronunciation: 'ลิฟ', meaningTh: 'อาศัยอยู่'),
        ];
      case 'fnd_v6_pron_teens_tens':
        return const [
          VocabDrillWord(
              word: 'thirteen', pronunciation: 'เธอร์ทีน', meaningTh: 'สิบสาม'),
          VocabDrillWord(
              word: 'thirty', pronunciation: 'เธอร์ตี้', meaningTh: 'สามสิบ'),
          VocabDrillWord(
              word: 'fourteen', pronunciation: 'ฟอร์ทีน', meaningTh: 'สิบสี่'),
          VocabDrillWord(
              word: 'forty', pronunciation: 'ฟอร์ตี้', meaningTh: 'สี่สิบ'),
          VocabDrillWord(
              word: 'fifteen', pronunciation: 'ฟิฟทีน', meaningTh: 'สิบห้า'),
          VocabDrillWord(
              word: 'fifty', pronunciation: 'ฟิฟตี้', meaningTh: 'ห้าสิบ'),
          VocabDrillWord(
              word: 'sixteen', pronunciation: 'ซิกซ์ทีน', meaningTh: 'สิบหก'),
          VocabDrillWord(
              word: 'sixty', pronunciation: 'ซิกซ์ตี้', meaningTh: 'หกสิบ'),
          VocabDrillWord(
              word: 'eighteen', pronunciation: 'เอททีน', meaningTh: 'สิบแปด'),
          VocabDrillWord(
              word: 'eighty', pronunciation: 'เอตี้', meaningTh: 'แปดสิบ'),
        ];
      case 'fnd_v6_pron_can_cant':
        return const [
          VocabDrillWord(
              word: 'I can swim',
              pronunciation: 'ไอ แคน สวิม',
              meaningTh: 'ฉันว่ายน้ำเป็น'),
          VocabDrillWord(
              word: "I can't swim",
              pronunciation: 'ไอ แคนท์ สวิม',
              meaningTh: 'ฉันว่ายน้ำไม่เป็น'),
          VocabDrillWord(
              word: 'She can drive',
              pronunciation: 'ชี แคน ไดรฟ์',
              meaningTh: 'เธอขับรถเป็น'),
          VocabDrillWord(
              word: "She can't drive",
              pronunciation: 'ชี แคนท์ ไดรฟ์',
              meaningTh: 'เธอขับรถไม่เป็น'),
          VocabDrillWord(
              word: 'can', pronunciation: 'แคน', meaningTh: 'สามารถ'),
          VocabDrillWord(
              word: "can't", pronunciation: 'แคนท์', meaningTh: 'ไม่สามารถ'),
          VocabDrillWord(
              word: 'I can help',
              pronunciation: 'ไอ แคน เฮลพ์',
              meaningTh: 'ฉันช่วยได้'),
          VocabDrillWord(
              word: "I can't help",
              pronunciation: 'ไอ แคนท์ เฮลพ์',
              meaningTh: 'ฉันช่วยไม่ได้'),
          VocabDrillWord(
              word: 'swim', pronunciation: 'สวิม', meaningTh: 'ว่ายน้ำ'),
          VocabDrillWord(
              word: 'drive', pronunciation: 'ไดรฟ์', meaningTh: 'ขับรถ'),
        ];
      case 'fnd_v6_pron_third_person_s':
        return const [
          VocabDrillWord(
              word: 'she works',
              pronunciation: 'ชี เวิร์คส์',
              meaningTh: 'เธอทำงาน'),
          VocabDrillWord(
              word: 'he likes', pronunciation: 'ฮี ไลค์ส', meaningTh: 'เขาชอบ'),
          VocabDrillWord(
              word: 'she watches',
              pronunciation: 'ชี วอทชิส',
              meaningTh: 'เธอดู'),
          VocabDrillWord(
              word: 'he goes', pronunciation: 'ฮี โกวซ์', meaningTh: 'เขาไป'),
          VocabDrillWord(
              word: 'works',
              pronunciation: 'เวิร์คส์',
              meaningTh: 'ทำงาน (he/she)'),
          VocabDrillWord(
              word: 'likes', pronunciation: 'ไลค์ส', meaningTh: 'ชอบ (he/she)'),
          VocabDrillWord(
              word: 'watches',
              pronunciation: 'วอทชิส',
              meaningTh: 'ดู (he/she)'),
          VocabDrillWord(
              word: 'goes', pronunciation: 'โกวซ์', meaningTh: 'ไป (he/she)'),
          VocabDrillWord(
              word: 'she lives',
              pronunciation: 'ชี ลิฟซ์',
              meaningTh: 'เธออาศัยอยู่'),
          VocabDrillWord(
              word: 'he plays',
              pronunciation: 'ฮี เพลย์ซ์',
              meaningTh: 'เขาเล่น'),
        ];
      case 'fnd_v6_pron_question_melody':
        return const [
          VocabDrillWord(
              word: 'Are you ready?',
              pronunciation: 'อาร์ ยู เรดดี้',
              meaningTh: 'คุณพร้อมหรือยัง?'),
          VocabDrillWord(
              word: 'Do you like it?',
              pronunciation: 'ดู ยู ไลค์ อิท',
              meaningTh: 'คุณชอบไหม?'),
          VocabDrillWord(
              word: 'Where are you?',
              pronunciation: 'แวร์ อาร์ ยู',
              meaningTh: 'คุณอยู่ที่ไหน?'),
          VocabDrillWord(
              word: 'What do you want?',
              pronunciation: 'ว็อท ดู ยู วอนท์',
              meaningTh: 'คุณต้องการอะไร?'),
          VocabDrillWord(
              word: 'Are you okay?',
              pronunciation: 'อาร์ ยู โอเค',
              meaningTh: 'คุณโอเคไหม?'),
          VocabDrillWord(
              word: 'Do you understand?',
              pronunciation: 'ดู ยู อันเดอร์สแตนด์',
              meaningTh: 'คุณเข้าใจไหม?'),
          VocabDrillWord(
              word: 'Where is it?',
              pronunciation: 'แวร์ อิส อิท',
              meaningTh: 'มันอยู่ที่ไหน?'),
          VocabDrillWord(
              word: 'What is this?',
              pronunciation: 'ว็อท อิส ดิส',
              meaningTh: 'นี่คืออะไร?'),
          VocabDrillWord(
              word: 'How are you?',
              pronunciation: 'ฮาว อาร์ ยู',
              meaningTh: 'คุณเป็นอย่างไร?'),
          VocabDrillWord(
              word: 'Can you help?',
              pronunciation: 'แคน ยู เฮลพ์',
              meaningTh: 'ช่วยได้ไหม?'),
        ];
      default:
        return const [];
    }
  }

  static bool hasEndDrill(String lessonId) =>
      drillWordsFor(lessonId).isNotEmpty &&
      LessonBriefings.isPlayable(lessonId);
}
