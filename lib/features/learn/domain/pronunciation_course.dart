import '../../../domain/entities/entities.dart';
import 'lesson_briefings.dart';

enum PronunciationItemStatus {
  completed,
  inProgress,
  notStarted,
  locked,
}

class PronunciationItem {
  const PronunciationItem({
    required this.id,
    required this.code,
    required this.titleEn,
    required this.titleTh,
    required this.estimatedMinutes,
  });

  final String id;
  final String code;
  final String titleEn;
  final String titleTh;
  final int estimatedMinutes;

  bool get isPlayable => LessonBriefings.isPlayable(id);

  String titleFor({required bool english}) => english ? titleEn : titleTh;
}

class PronunciationChapter {
  const PronunciationChapter({
    required this.id,
    required this.number,
    required this.emoji,
    required this.titleEn,
    required this.titleTh,
    required this.items,
  });

  final String id;
  final int number;
  final String emoji;
  final String titleEn;
  final String titleTh;
  final List<PronunciationItem> items;

  String titleFor({required bool english}) => english ? titleEn : titleTh;
}

/// Clear English course shown on Games → Pronunciation.
/// Chapters 1–2 are new phonics lessons. Chapters 3–7 keep the existing
/// speaking lessons under the new names and order.
abstract final class PronunciationCourse {
  static const totalCount = 54;

  static const chapters = <PronunciationChapter>[
    PronunciationChapter(
      id: 'unlock_sound_code',
      number: 1,
      emoji: '🔤',
      titleEn: 'Unlock the Sound Code',
      titleTh: 'เริ่มอ่านจากเสียง',
      items: [
        PronunciationItem(
          id: 'pron_phonics_01_first_code',
          code: '1.1',
          titleEn: 'Your First Sound Code',
          titleTh: 'เสียงแรกที่อ่านเป็นคำ',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_02_more_words',
          code: '1.2',
          titleEn: 'Build More Words',
          titleTh: 'ผสมเสียงเป็นคำเพิ่ม',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_03_short_e',
          code: '1.3',
          titleEn: 'Meet Short E',
          titleTh: 'อ่านคำด้วยเสียง E',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_04_short_o',
          code: '1.4',
          titleEn: 'Meet Short O',
          titleTh: 'อ่านคำด้วยเสียง O',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_05_short_u',
          code: '1.5',
          titleEn: 'Meet Short U',
          titleTh: 'อ่านคำด้วยเสียง U',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_06_more_sounds',
          code: '1.6',
          titleEn: 'More Sounds, More Words',
          titleTh: 'อ่านด้วยเสียง F L R',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_07_first_sound',
          code: '1.7',
          titleEn: 'Read the First Sound',
          titleTh: 'อ่านด้วยเสียง W V J',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_08_basic_code',
          code: '1.8',
          titleEn: 'Finish the Basic Code',
          titleTh: 'อ่านด้วยเสียง Y Z',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_09_two_sounds',
          code: '1.9',
          titleEn: 'One Letter, Two Sounds',
          titleTh: 'หนึ่งตัวไม่ได้แปลว่าหนึ่งเสียง',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_10_first_phrases',
          code: '1.10',
          titleEn: 'Read Your First Phrases',
          titleTh: 'อ่านวลีแรกของคุณ',
          estimatedMinutes: 4,
        ),
      ],
    ),
    PronunciationChapter(
      id: 'patterns_that_travel',
      number: 2,
      emoji: '🧩',
      titleEn: 'Patterns That Travel',
      titleTh: 'อ่านคำใหม่ด้วยรูปสะกดที่คุ้นเคย',
      items: [
        PronunciationItem(
          id: 'pron_phonics_11_sh',
          code: '2.1',
          titleEn: 'SH Together',
          titleTh: 'SH สองตัวหนึ่งเสียง',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_12_ch',
          code: '2.2',
          titleEn: 'CH Together',
          titleTh: 'อ่านคำด้วย CH',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_13_th',
          code: '2.3',
          titleEn: 'Meet TH',
          titleTh: 'รู้จักสองเสียงของ TH',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_14_ng_nk',
          code: '2.4',
          titleEn: 'NG and NK',
          titleTh: 'อ่านคำลงท้าย NG NK',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_15_a_e',
          code: '2.5',
          titleEn: 'Cap to Cape',
          titleTh: 'E ท้ายเปลี่ยนเสียง A',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_16_i_e',
          code: '2.6',
          titleEn: 'Kit to Kite',
          titleTh: 'E ท้ายเปลี่ยนเสียง I',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_17_o_e',
          code: '2.7',
          titleEn: 'Hop to Hope',
          titleTh: 'E ท้ายเปลี่ยนเสียง O',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_18_ee_ea',
          code: '2.8',
          titleEn: 'EE and EA',
          titleTh: 'สองรูปสะกด เสียงที่คุ้นกัน',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_19_ai_ay',
          code: '2.9',
          titleEn: 'AI and AY',
          titleTh: 'อ่านคำด้วย AI AY',
          estimatedMinutes: 4,
        ),
        PronunciationItem(
          id: 'pron_phonics_20_oa',
          code: '2.10',
          titleEn: 'OA Words',
          titleTh: 'อ่านคำด้วย OA',
          estimatedMinutes: 4,
        ),
      ],
    ),
    PronunciationChapter(
      id: 'clear_sounds_thai',
      number: 3,
      emoji: '🌱',
      titleEn: 'Clear Sounds for Thai Speakers',
      titleTh: 'ออกเสียงให้ชัด',
      items: [
        PronunciationItem(
          id: 'pron_th_1',
          code: '3.1',
          titleEn: 'TH Sound (think)',
          titleTh: 'เสียง TH (think)',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_th_2',
          code: '3.2',
          titleEn: 'TH Sound (this)',
          titleTh: 'เสียง TH (this)',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_w_1',
          code: '3.3',
          titleEn: 'W Sound',
          titleTh: 'เสียง W',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_v_1',
          code: '3.4',
          titleEn: 'V Sound',
          titleTh: 'เสียง V',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_rl_1',
          code: '3.5',
          titleEn: 'R vs L',
          titleTh: 'เสียง R กับ L',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_end_t_1',
          code: '3.6',
          titleEn: 'Ending T',
          titleTh: 'เสียง T ท้ายคำ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_end_d_1',
          code: '3.7',
          titleEn: 'Ending D',
          titleTh: 'เสียง D ท้ายคำ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_review_1',
          code: '3.8',
          titleEn: 'Review Challenge',
          titleTh: 'ทบทวนรวมเสียง',
          estimatedMinutes: 6,
        ),
      ],
    ),
    PronunciationChapter(
      id: 'clean_word_endings',
      number: 4,
      emoji: '🔄',
      titleEn: 'Clean Word Endings',
      titleTh: 'จบคำให้ครบ',
      items: [
        PronunciationItem(
          id: 'pron_no_add_1',
          code: '4.1',
          titleEn: "Don't Add Sounds",
          titleTh: 'อย่าเติมเสียง',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_end_l_1',
          code: '4.2',
          titleEn: 'Ending L Sounds',
          titleTh: 'เสียง L ท้ายคำ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_no_drop_1',
          code: '4.3',
          titleEn: "Don't Drop Sounds",
          titleTh: 'อย่าตัดเสียงท้าย',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_final_s_1',
          code: '4.4',
          titleEn: 'Final S Sounds',
          titleTh: 'เสียง S ท้ายคำ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_tricky_1',
          code: '4.5',
          titleEn: 'Tricky Words',
          titleTh: 'คำที่อ่านไม่ง่าย',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_silent_1',
          code: '4.6',
          titleEn: 'Silent Letters',
          titleTh: 'ตัวอักษรเงียบ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_ed_1',
          code: '4.7',
          titleEn: 'ED Endings',
          titleTh: 'เสียง ED ท้ายคำ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_review_2',
          code: '4.8',
          titleEn: 'Review Challenge',
          titleTh: 'ทบทวนนิสัยการพูด',
          estimatedMinutes: 6,
        ),
      ],
    ),
    PronunciationChapter(
      id: 'tune_your_vowels',
      number: 5,
      emoji: '🔤',
      titleEn: 'Tune Your Vowels',
      titleTh: 'ฝึกเสียงสระ',
      items: [
        PronunciationItem(
          id: 'pron_short_i_1',
          code: '5.1',
          titleEn: 'Short vs Long I',
          titleTh: 'เสียง I สั้น vs ยาว',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_short_u_1',
          code: '5.2',
          titleEn: 'Short vs Long U',
          titleTh: 'เสียง U สั้น vs ยาว',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_e_a_1',
          code: '5.3',
          titleEn: 'E vs A',
          titleTh: 'เสียง E กับ A',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_o_1',
          code: '5.4',
          titleEn: 'O Sounds',
          titleTh: 'เสียง O',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_diph_1',
          code: '5.5',
          titleEn: 'Diphthongs',
          titleTh: 'สระคู่',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_review_5',
          code: '5.6',
          titleEn: 'Mixed Sound Challenge',
          titleTh: 'ท้าทายเสียงผสม',
          estimatedMinutes: 6,
        ),
      ],
    ),
    PronunciationChapter(
      id: 'find_the_beat',
      number: 6,
      emoji: '🎵',
      titleEn: 'Find the Beat',
      titleTh: 'จับจังหวะการพูด',
      items: [
        PronunciationItem(
          id: 'pron_stress_1',
          code: '6.1',
          titleEn: 'Word Stress I',
          titleTh: 'เน้นเสียงคำ 2 พยางค์',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_stress_2',
          code: '6.2',
          titleEn: 'Word Stress II',
          titleTh: 'เน้นพยางค์หลัง',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_sent_stress_1',
          code: '6.3',
          titleEn: 'Sentence Stress',
          titleTh: 'เน้นคำสำคัญในประโยค',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_weak_1',
          code: '6.4',
          titleEn: 'Weak Words',
          titleTh: 'คำเล็ก ๆ พูดเบาลง',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_rhythm_1',
          code: '6.5',
          titleEn: 'Rhythm',
          titleTh: 'จังหวะของประโยค',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_review_3',
          code: '6.6',
          titleEn: 'Review Challenge',
          titleTh: 'ทบทวนจังหวะและการเน้น',
          estimatedMinutes: 6,
        ),
      ],
    ),
    PronunciationChapter(
      id: 'speak_smooth_chunks',
      number: 7,
      emoji: '🌊',
      titleEn: 'Speak in Smooth Chunks',
      titleTh: 'พูดเชื่อมกันอย่างเป็นธรรมชาติ',
      items: [
        PronunciationItem(
          id: 'pron_link_1',
          code: '7.1',
          titleEn: 'Linking Sounds I',
          titleTh: 'เชื่อมเสียงพยัญชนะ + สระ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_link_2',
          code: '7.2',
          titleEn: 'Linking Sounds II',
          titleTh: 'เชื่อมเสียงสระ + สระ',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_reduce_1',
          code: '7.3',
          titleEn: 'Reductions',
          titleTh: 'คำที่เจ้าของภาษาพูดสั้นลง',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_natural_1',
          code: '7.4',
          titleEn: 'Natural Phrases',
          titleTh: 'ประโยคที่พูดลื่น',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_flow_1',
          code: '7.5',
          titleEn: 'Everyday Flow',
          titleTh: 'ฝึกประโยคจริง',
          estimatedMinutes: 5,
        ),
        PronunciationItem(
          id: 'pron_review_4',
          code: '7.6',
          titleEn: 'Review Challenge',
          titleTh: 'ทบทวนการพูดลื่น',
          estimatedMinutes: 6,
        ),
      ],
    ),
  ];

  static const lessonIds = {
    'pron_phonics_01_first_code',
    'pron_phonics_02_more_words',
    'pron_phonics_03_short_e',
    'pron_phonics_04_short_o',
    'pron_phonics_05_short_u',
    'pron_phonics_06_more_sounds',
    'pron_phonics_07_first_sound',
    'pron_phonics_08_basic_code',
    'pron_phonics_09_two_sounds',
    'pron_phonics_10_first_phrases',
    'pron_phonics_11_sh',
    'pron_phonics_12_ch',
    'pron_phonics_13_th',
    'pron_phonics_14_ng_nk',
    'pron_phonics_15_a_e',
    'pron_phonics_16_i_e',
    'pron_phonics_17_o_e',
    'pron_phonics_18_ee_ea',
    'pron_phonics_19_ai_ay',
    'pron_phonics_20_oa',
    'pron_th_1',
    'pron_th_2',
    'pron_w_1',
    'pron_v_1',
    'pron_rl_1',
    'pron_end_t_1',
    'pron_end_d_1',
    'pron_review_1',
    'pron_no_add_1',
    'pron_end_l_1',
    'pron_no_drop_1',
    'pron_final_s_1',
    'pron_tricky_1',
    'pron_silent_1',
    'pron_ed_1',
    'pron_review_2',
    'pron_short_i_1',
    'pron_short_u_1',
    'pron_e_a_1',
    'pron_o_1',
    'pron_diph_1',
    'pron_review_5',
    'pron_stress_1',
    'pron_stress_2',
    'pron_sent_stress_1',
    'pron_weak_1',
    'pron_rhythm_1',
    'pron_review_3',
    'pron_link_1',
    'pron_link_2',
    'pron_reduce_1',
    'pron_natural_1',
    'pron_flow_1',
    'pron_review_4',
  };

  static PronunciationChapter? chapterForLesson(String lessonId) {
    for (final chapter in chapters) {
      if (chapter.items.any((item) => item.id == lessonId)) {
        return chapter;
      }
    }
    return null;
  }

  static PronunciationItem? itemById(String lessonId) {
    for (final chapter in chapters) {
      for (final item in chapter.items) {
        if (item.id == lessonId) return item;
      }
    }
    return null;
  }

  static int completedCount(LessonProgress? progress) {
    var count = 0;
    for (final chapter in chapters) {
      for (final item in chapter.items) {
        if (progress?.itemFor(item.id)?.status ==
            LessonProgressStatus.completed) {
          count++;
        }
      }
    }
    return count;
  }

  static double progressFraction(LessonProgress? progress) {
    if (totalCount == 0) return 0;
    return completedCount(progress) / totalCount;
  }

  static PronunciationItemStatus itemStatus(
    PronunciationItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    final status = progress?.itemFor(item.id)?.status;
    if (status == LessonProgressStatus.completed) {
      return PronunciationItemStatus.completed;
    }
    // forceUnlock cannot invent lesson content — still need a briefing.
    if (!item.isPlayable) return PronunciationItemStatus.locked;
    if (status == LessonProgressStatus.inProgress) {
      return PronunciationItemStatus.inProgress;
    }
    final next = nextPlayableLessonId(progress);
    if (next != null && item.id == next) {
      return PronunciationItemStatus.inProgress;
    }
    return PronunciationItemStatus.notStarted;
  }

  static String? nextPlayableLessonId(LessonProgress? progress) {
    if (progress == null) {
      for (final chapter in chapters) {
        for (final item in chapter.items) {
          if (item.isPlayable) return item.id;
        }
      }
      return null;
    }
    final orderedIds = [
      for (final chapter in chapters)
        for (final item in chapter.items) item.id,
    ];
    return progress.resumeOrFirstIncomplete(
      orderedIds,
      isEligible: (id) {
        final item = itemById(id);
        return item != null && item.isPlayable;
      },
    );
  }

  static PronunciationItem? nextPlayableAfter(String lessonId) {
    final flat = [for (final c in chapters) ...c.items];
    final index = flat.indexWhere((item) => item.id == lessonId);
    if (index < 0) return null;
    for (var i = index + 1; i < flat.length; i++) {
      if (flat[i].isPlayable) return flat[i];
    }
    return null;
  }
}
