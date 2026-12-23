import 'package:flutter/foundation.dart';

enum ContentLocale { th, en }

extension ContentLocaleStorage on ContentLocale {
  String get storageKey => name;

  static ContentLocale fromStorage(String? value) {
    if (value == ContentLocale.en.name) return ContentLocale.en;
    return ContentLocale.th;
  }
}

/// Pure helpers for mission objective copy. Locale comes from [contentLocaleProvider].
class ContentLocaleResolver {
  static ContentLocale fromDevice() {
    final code = PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    if (code == 'en') return ContentLocale.en;
    return ContentLocale.th;
  }

  static bool isEnglish(ContentLocale locale) => locale == ContentLocale.en;

  static String goalsSectionLabel(ContentLocale locale) => isEnglish(locale)
      ? 'Your goals for today:'
      : 'ภารกิจกล้วยๆ ของคุณวันนี้ (Goal):';

  static String situationSectionLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Situation:' : 'สถานการณ์:';

  static String missionIntroTip(ContentLocale locale) => isEnglish(locale)
      ? 'Tip: Stuck for words? Tap [Hint] anytime during the mission.'
      : 'ทิปส์: คิดคำไม่ออก? กดปุ่ม [คิดคำไม่ออก] ได้ตลอดเวลา';

  static String openingStartLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Start talking' : 'เริ่มคุย';

  static String openingWatchAgain(ContentLocale locale) =>
      isEnglish(locale) ? 'Watch the opening again' : 'ดูฉากเปิดอีกครั้ง';

  static String openingWarmup(ContentLocale locale) =>
      isEnglish(locale) ? 'Practice the words first' : 'ซ้อมออกเสียงก่อน';

  static String startMissionLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Start the mission!' : 'เริ่มภารกิจกันเลย!';

  static String notEnoughBananasLabel(int bananaCost, ContentLocale locale) =>
      notEnoughBananasShortLabel(locale);

  static String notEnoughBananasShortLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Not enough bananas' : 'กล้วยไม่พอ';

  static String muteNarrationLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Mute narration' : 'ปิดเสียงบรรยาย';

  static String scenarioIntroBackLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Back' : 'กลับ';

  static String scenarioIntroBody(ContentLocale locale) => isEnglish(locale)
      ? "Time to use the English you've practiced."
      : 'ถึงเวลาใช้ภาษาอังกฤษที่คุณฝึกมา';

  static String scenarioIntroStartLabel(ContentLocale locale) =>
      isEnglish(locale) ? "Ready? Let's go!" : 'พร้อมแล้ว เริ่มเลย!';

  static String scenarioIntroBadge(
    ContentLocale locale, {
    required bool checkpoint,
    required bool chapterCheck,
  }) {
    if (checkpoint) {
      return isEnglish(locale) ? 'CHECKPOINT' : 'ด่านทดสอบ';
    }
    if (chapterCheck) {
      return isEnglish(locale) ? 'CHAPTER CHECK' : 'บททดสอบท้ายบท';
    }
    return isEnglish(locale) ? 'FINAL CHALLENGE' : 'บททดสอบสุดท้าย';
  }

  static String scenarioIntroTitle(
    ContentLocale locale, {
    required bool checkpoint,
    required bool minnie,
    required bool nina,
  }) {
    if (checkpoint) {
      return isEnglish(locale)
          ? "Checkpoint\nUse everything you've learned"
          : 'ด่านทดสอบ\nใช้ทุกอย่างที่เรียนมา';
    }
    if (nina) {
      return isEnglish(locale)
          ? 'After School\nwith Nina'
          : 'หลังเลิกเรียน\nกับ Nina';
    }
    if (minnie) {
      return isEnglish(locale)
          ? 'A Little Chat\nwith T.Minnie'
          : 'คุยสั้น ๆ\nกับ T.Minnie';
    }
    return isEnglish(locale)
        ? 'Final challenge\nwith Teacher John'
        : 'บททดสอบสุดท้าย\nกับ Teacher John';
  }

  // --- Home ---

  static String hiUser(String userName, ContentLocale locale) =>
      isEnglish(locale) ? 'Hi, $userName!' : 'สวัสดี, $userName!';

  static String streakPillSuffix(ContentLocale locale) =>
      isEnglish(locale) ? ' day streak' : ' วันต่อเนื่อง';

  static String streakSheetDaysTitle(int days, ContentLocale locale) =>
      isEnglish(locale) ? '$days-day streak' : '$days วันติด';

  static String streakSheetEncouragement(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Great job keeping it going!'
          : 'ฝึกต่อเนื่องได้เยี่ยมมาก!';

  static String streakSheetSaveTitle(ContentLocale locale) => 'Streak Save';

  static String streakSheetSaveBody(int days, ContentLocale locale) => isEnglish(
          locale)
      ? 'You can miss $days more day${days == 1 ? '' : 's'} without losing your streak'
      : 'คุณพลาดได้อีก $days วัน โดย Streak ไม่หาย';

  static String streakSheetViewPath(ContentLocale locale) =>
      isEnglish(locale) ? 'View streak path' : 'ดูเส้นทาง Streak';

  static String streakDaysLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'day streak' : 'วันต่อเนื่อง';

  static String streakContinueLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue  →' : 'ไปต่อ  →';

  static String streakDaysToNextStage(
    int days,
    String nextTitle,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? '$days more day${days == 1 ? '' : 's'} to $nextTitle'
          : 'อีก $days วันถึง$nextTitle';

  static String streakShareTagline(ContentLocale locale) => isEnglish(locale)
      ? 'Practice speaking English every day'
      : 'ฝึกพูดภาษาอังกฤษทุกวัน';

  static String streakHomeLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Home' : 'หน้าหลัก';

  static String streakShareStatsLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Share streak' : 'แชร์สถิติวันต่อเนื่อง';

  static String streakShareAction(ContentLocale locale) =>
      isEnglish(locale) ? 'Share' : 'แชร์';

  static String streakSaveImage(ContentLocale locale) =>
      isEnglish(locale) ? 'Save image' : 'บันทึกรูป';

  static String streakSaveImageDone(ContentLocale locale) =>
      isEnglish(locale) ? 'Image saved' : 'บันทึกรูปแล้ว';

  static String streakSaveImageFailed(ContentLocale locale) =>
      isEnglish(locale) ? 'Could not save the image' : 'บันทึกรูปไม่สำเร็จ';

  static String streakShareFailed(ContentLocale locale) => isEnglish(locale)
      ? 'Could not create the share image'
      : 'สร้างรูปแชร์ไม่สำเร็จ';

  static String streakShareCaption(int days, ContentLocale locale) => isEnglish(
          locale)
      ? 'I have practiced speaking English for $days day${days == 1 ? '' : 's'} in a row — Banana English'
      : 'ฉันฝึกพูดภาษาอังกฤษต่อเนื่อง $days วันแล้ว — Banana English';

  static String streakLoadFailed(ContentLocale locale) => isEnglish(locale)
      ? 'Could not load streak'
      : 'โหลดข้อมูล streak ไม่สำเร็จ';

  static String chapterLabel(int chapterNumber, ContentLocale locale) =>
      isEnglish(locale) ? 'Chapter $chapterNumber' : 'บทที่ $chapterNumber';

  static String completedMissions(
    int completed,
    int total,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Completed $completed/$total'
          : 'เสร็จแล้ว $completed/$total';

  static String startSpeakingLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Start Speaking' : 'เริ่มพูดเลย';

  static String practiceAgainLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Practice Again' : 'ฝึกอีกครั้ง';

  static String startMissionWithCost(int bananaCost, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Start mission ($bananaCost bananas)'
          : 'เริ่มภารกิจ (ใช้ $bananaCost กล้วย)';

  static String difficultyPrefix(ContentLocale locale) =>
      isEnglish(locale) ? 'Level: ' : 'ระดับ: ';

  static String minutesLabel(int minutes, ContentLocale locale) =>
      isEnglish(locale) ? '  •  ~$minutes min' : '  •  ~$minutes นาที';

  static String difficultyValue(String difficulty, ContentLocale locale) {
    if (isEnglish(locale)) {
      return switch (difficulty) {
        'easy' => 'Easy',
        'medium' => 'Medium',
        'hard' => 'Hard',
        _ => 'Easy',
      };
    }
    return switch (difficulty) {
      'easy' => 'ง่าย',
      'medium' => 'ปานกลาง',
      'hard' => 'ยาก',
      _ => 'ง่าย',
    };
  }

  static String newChapterBadge(ContentLocale locale) =>
      isEnglish(locale) ? 'NEW CHAPTER' : 'บทใหม่';

  static String newChapterUnlocked(ContentLocale locale) =>
      isEnglish(locale) ? 'New chapter unlocked!' : 'ปลดล็อกบทใหม่แล้ว!';

  static String nextChapterLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Next Chapter' : 'บทต่อไป';

  static String moreMissions(int count, ContentLocale locale) =>
      isEnglish(locale) ? '+$count More' : '+$count อื่นๆ';

  static String unlockHintPrefix(ContentLocale locale) =>
      isEnglish(locale) ? 'Complete 1 mission in ' : 'เล่นจบ 1 ภารกิจใน ';

  static String unlockHintSuffix(ContentLocale locale) =>
      isEnglish(locale) ? '\nto unlock' : '\nเพื่อปลดล็อก';

  static String noSeriesAvailable(ContentLocale locale) => isEnglish(locale)
      ? 'No series yet. Try refreshing.'
      : 'ยังไม่มีซีรีส์ให้เรียน ลองรีเฟรชอีกครั้งนะ';

  static String allSeriesCompleted(ContentLocale locale) => isEnglish(locale)
      ? 'Congrats! You finished every series.'
      : 'ยินดีด้วย! คุณทำครบทุกซีรีส์แล้ว';

  static String seriesProgressLoadFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not load series progress. Try reopening the app.'
          : 'โหลดความคืบหน้าซีรีส์ไม่สำเร็จ ลองปิดแล้วเปิดแอปใหม่นะ';

  static String seriesLoadFailed(Object error, ContentLocale locale) {
    final generic = isEnglish(locale)
        ? 'Could not load home data. Please try again.'
        : 'โหลดข้อมูลหน้าหลักไม่สำเร็จ กรุณาลองใหม่อีกครั้ง';
    return kDebugMode ? '$generic\n$error' : generic;
  }

  static String notEnoughBananasSnack(ContentLocale locale) => isEnglish(locale)
      ? 'Not enough bananas to start this mission'
      : 'กล้วยไม่พอสำหรับเริ่มภารกิจนี้';

  static String noNextMissionInSeries(ContentLocale locale) => isEnglish(locale)
      ? 'No next mission found in this series'
      : 'ไม่พบภารกิจถัดไปในซีรีส์นี้';

  static String noMissionsInSeries(ContentLocale locale) => isEnglish(locale)
      ? 'No missions in this series'
      : 'ไม่พบภารกิจในซีรีส์นี้';

  static String homeTodaysMissionLabel(ContentLocale locale) =>
      isEnglish(locale) ? "Today's Mission" : 'ภารกิจวันนี้';

  static String missionLoadFailed(Object error, ContentLocale locale) {
    final generic = isEnglish(locale)
        ? 'Could not load missions. Please try again.'
        : 'โหลดภารกิจไม่สำเร็จ กรุณาลองใหม่อีกครั้ง';
    return kDebugMode ? '$generic\n$error' : generic;
  }

  static String minutesChip(int minutes, ContentLocale locale) =>
      isEnglish(locale) ? '$minutes min' : '$minutes นาที';

  // --- Journey ---

  static String yourChapters(ContentLocale locale) =>
      isEnglish(locale) ? 'Your Chapters' : 'บทเรียนของคุณ';

  static String levelLabel(int level, ContentLocale locale) =>
      isEnglish(locale) ? 'Level $level' : 'เลเวล $level';

  static String nextLevelLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Next Level' : 'เลเวลถัดไป';

  static String seedsLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Gems' : 'Gems';

  static String currentStreakLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Current Streak' : 'ต่อเนื่อง';

  static String dayStreakLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Day Streak' : 'วันต่อเนื่อง';

  /// e.g. "อีก 1,000 XP ถึง Level 2" — call sites style the placeholders.
  static String xpUntilNextLevelPrompt(
    String xpRemaining,
    int nextLevel,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? '$xpRemaining XP to Level $nextLevel'
          : 'อีก $xpRemaining XP ถึง Level $nextLevel';

  static String missionsCompleted(int done, int total, ContentLocale locale) =>
      isEnglish(locale)
          ? '$done / $total Missions Completed'
          : 'เสร็จแล้ว $done / $total ภารกิจ';

  static String chapterStatusCompleted(ContentLocale locale) =>
      isEnglish(locale) ? 'Completed' : 'เสร็จแล้ว';

  static String chapterStatusInProgress(ContentLocale locale) =>
      isEnglish(locale) ? 'Current Mission' : 'ภารกิจปัจจุบัน';

  static String chapterStatusLocked(ContentLocale locale) =>
      isEnglish(locale) ? 'Locked' : 'ล็อกอยู่';

  static String journeyLoadFailed(ContentLocale locale) => isEnglish(locale)
      ? 'Could not load Journey data'
      : 'โหลดข้อมูล Journey ไม่สำเร็จ';

  static String retryLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Retry' : 'ลองใหม่';

  static String myJourneyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'My Growth' : 'การเติบโตของฉัน';

  static String englishLevelTestTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Level test' : 'Level test';

  static String englishLevelTestSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Find your English level A1 – B1'
          : 'ค้นหาระดับภาษาอังกฤษของคุณ A1 – B1';

  static String englishLevelTestMonthlyLimit(ContentLocale locale) =>
      isEnglish(locale)
          ? 'You already took the Level test. Try again later.'
          : 'วัดระดับไปแล้ว ลองใหม่เมื่อครบกำหนดนะ';

  static String englishLevelTestBlurb(ContentLocale locale) => isEnglish(locale)
      ? 'Measure your English by talking with Teacher Bee'
      : 'วัดระดับภาษาอังกฤษของคุณผ่านการพูดคุยกับครูบี';

  static String englishLevelTestEveryNDays(ContentLocale locale, int days) =>
      isEnglish(locale) ? 'Retake every $days days' : 'สอบได้ทุก $days วัน';

  static String englishLevelTestAvailableIn(ContentLocale locale) =>
      isEnglish(locale) ? 'You can take it again in' : 'สอบได้อีกครั้งใน';

  static String englishLevelTestDaysCount(ContentLocale locale, int days) =>
      isEnglish(locale) ? '$days days' : '$days วัน';

  static String gameLevelLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Game Level' : 'Game Level';

  static String takeTestCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Take Test' : 'วัดระดับ';

  static String collectiblesCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Collectibles' : 'ของสะสม';

  static String placementTopPercent(int percent) => 'Top $percent%';

  static String growthShareLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Share' : 'แชร์';

  static String growthShareCaption(ContentLocale locale, String? band) {
    final level = band == null || band.trim().isEmpty ? '' : ' $band';
    return isEnglish(locale)
        ? 'My English level on Banana English:$level 🍌'
        : 'ระดับภาษาอังกฤษของฉันใน Banana English:$level 🍌';
  }

  static String growthShareFailed(ContentLocale locale) => isEnglish(locale)
      ? "Couldn't create the image. Please try again."
      : 'สร้างรูปไม่สำเร็จ ลองใหม่อีกครั้งนะ';

  static String placementBetterThanBody(ContentLocale locale, int percent) =>
      isEnglish(locale)
          ? 'Your score is higher than $percent% of people who took the '
              'Placement Test on Banana English'
          : 'คุณมีคะแนนสูงกว่า $percent% ของผู้ที่ทำ Placement Test ใน '
              'Banana English';

  static String okLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'OK' : 'ตกลง';

  static String recentActivityTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Recent Conversations' : 'บทสนทนาล่าสุด';

  static String notificationsTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Notifications' : 'การแจ้งเตือน';

  static String notificationsEmptyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'No notifications yet' : 'ยังไม่มีการแจ้งเตือน';

  static String notificationsEmptyBody(ContentLocale locale) =>
      isEnglish(locale)
          ? 'When Teacher B sends you a reminder, it will show up here.'
          : 'พอครูพี่บีส่งเตือนมา จะแสดงที่นี่นะครับ';

  static String notificationsMarkAllRead(ContentLocale locale) =>
      isEnglish(locale) ? 'Mark all as read' : 'อ่านทั้งหมดแล้ว';

  static String notificationsLoadFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not load notifications'
          : 'โหลดการแจ้งเตือนไม่สำเร็จ';

  static String notificationRelativeTime(
      DateTime sentAt, ContentLocale locale) {
    final diff = DateTime.now().difference(sentAt);
    if (diff.inMinutes < 1) {
      return isEnglish(locale) ? 'Just now' : 'เมื่อสักครู่';
    }
    if (diff.inHours < 1) {
      final mins = diff.inMinutes;
      return isEnglish(locale) ? '${mins}m ago' : '$mins นาทีที่แล้ว';
    }
    if (diff.inDays < 1) {
      final hours = diff.inHours;
      return isEnglish(locale) ? '${hours}h ago' : '$hours ชม.ที่แล้ว';
    }
    if (diff.inDays < 7) {
      final days = diff.inDays;
      return isEnglish(locale) ? '${days}d ago' : '$days วันที่แล้ว';
    }
    final day = sentAt.day.toString().padLeft(2, '0');
    final month = sentAt.month.toString().padLeft(2, '0');
    return '${sentAt.year}-$month-$day';
  }

  static String viewAllLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'View All' : 'ดูทั้งหมด';

  static String achievementsTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Achievements' : 'ความสำเร็จ';

  static String journeyProgressTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Progress' : 'ความก้าวหน้า';

  static String learningStatsTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Stats' : 'สถิติ';

  static String statsLessonsLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Lessons' : 'บทเรียน';

  static String statsSentencesLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Sentences' : 'ประโยค';

  static String statsMinutesLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Minutes' : 'นาที';

  static String statsLongestStreakLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Longest Streak' : 'สตรีคสูงสุด';

  static String statsDaysUnit(ContentLocale locale) =>
      isEnglish(locale) ? 'days' : 'วัน';

  static String achievementsUnlockedCount(
    ContentLocale locale, {
    required int unlocked,
    required int total,
  }) =>
      isEnglish(locale)
          ? '$unlocked of $total unlocked'
          : 'ปลดล็อกแล้ว $unlocked จาก $total';

  static String achievementProgressLabel(
    ContentLocale locale, {
    required int progress,
    required int target,
  }) =>
      isEnglish(locale)
          ? 'Progress $progress / $target'
          : 'ความคืบหน้า $progress / $target';

  static String newBadgeUnlockedLabel(ContentLocale locale, int count) =>
      isEnglish(locale)
          ? 'NEW BADGE${count == 1 ? '' : 'S'} UNLOCKED!'
          : 'ปลดล็อกเหรียญใหม่!';

  static String achievementUnlockedOn(ContentLocale locale, String date) =>
      isEnglish(locale) ? 'Unlocked on $date' : 'ปลดล็อกเมื่อ $date';

  static String achievementLockedLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Locked' : 'ยังล็อกอยู่';

  static String achievementRewardLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Reward' : 'รางวัล';

  static String achievementClaimLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Claim Reward' : 'รับรางวัล';

  static String achievementClaimedLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Reward claimed' : 'รับรางวัลแล้ว';

  static String achievementClaimLockedLabel(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Unlock this badge to claim'
          : 'ปลดล็อกเหรียญนี้ก่อนถึงรับรางวัลได้';

  static String achievementClaimFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not claim the reward. Please try again.'
          : 'รับรางวัลไม่สำเร็จ ลองใหม่อีกครั้ง';

  static String achievementClaimSuccess(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Reward added to your account!'
          : 'รับรางวัลเรียบร้อย!';

  static String achievementPendingRewards(ContentLocale locale, int count) =>
      isEnglish(locale)
          ? '$count reward${count == 1 ? '' : 's'} waiting to be claimed'
          : 'มีรางวัลรอรับ $count ชิ้น';

  static String rewardsCollectionTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Rewards Collection' : 'ของสะสม';

  static String rewardsCollectionShort(ContentLocale locale) =>
      isEnglish(locale) ? 'Collection' : 'ของสะสม';

  static String perfectStarsTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Perfect Stars' : 'Perfect Stars';

  static String perfectStarsUnit(ContentLocale locale) =>
      isEnglish(locale) ? 'perfects' : 'perfects';

  static String rewardsCollectionEmpty(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Unlock badges to earn outfits'
          : 'ปลดล็อกเหรียญเพื่อรับไอเทม';

  static String outfitLockedHint(ContentLocale locale) =>
      isEnglish(locale) ? 'Locked' : 'ยังไม่ได้รับ';

  static String achievementCategoryTitle(
    ContentLocale locale,
    String category,
  ) {
    final en = isEnglish(locale);
    switch (category) {
      case 'getting_started':
        return en ? 'Getting Started' : 'เริ่มต้น';
      case 'learning':
        return en ? 'Learning' : 'การเรียน';
      case 'speaking':
        return en ? 'Speaking' : 'การพูด';
      case 'consistency':
        return en ? 'Consistency' : 'ความสม่ำเสมอ';
      case 'skill':
        return en ? 'Skill' : 'ทักษะ';
      case 'explorer':
        return en ? 'Explorer' : 'นักสำรวจ';
      default:
        return en ? 'Other' : 'อื่นๆ';
    }
  }

  static String activityEmpty(ContentLocale locale) => isEnglish(locale)
      ? 'Complete a mission to see your conversations here'
      : 'ทำภารกิจเพื่อดูบทสนทนาของคุณที่นี่';

  static String activityCompletedLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Completed' : 'เสร็จแล้ว';

  static String allMissionsFilterLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'All Missions' : 'ทุกภารกิจ';

  static String yourConversationLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Your Conversation' : 'บทสนทนาของคุณ';

  static String conversationResultLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Mission Success' : 'ภารกิจสำเร็จ';

  static String turnSummaryGreatLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Great' : 'ดีมาก';

  static String turnSummaryAdjustLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Adjust' : 'ควรปรับ';

  static String turnSummaryPracticeLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Practice more' : 'ควรฝึกเพิ่ม';

  static String sentenceCountLabel(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? '$count sentence${count == 1 ? '' : 's'}'
          : '$count ประโยค';

  static String viewFullConversationLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'View full conversation' : 'ดูบทสนทนาทั้งหมด';

  static String keyTakeawaysLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Key Takeaways' : 'สรุปสำคัญ';

  static String youDidGreatLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'You did great' : 'คุณทำได้ดี';

  static String improveLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Improve' : 'ควรปรับปรุง';

  static String aiTipsLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Tips for you' : 'คำแนะนำสำหรับคุณ';

  static String wordsToImproveLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Words to Improve' : 'คำที่ควรฝึก';

  static String speakingSkillsTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Speaking Skills' : 'ทักษะการพูด';

  static String speakingSkillsInfoTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'About these skills' : 'เกี่ยวกับทักษะเหล่านี้';

  static String speakingSkillLabel(String key, ContentLocale locale) {
    switch (key) {
      case 'pronunciation':
        return isEnglish(locale) ? 'Pronunciation' : 'การออกเสียง';
      case 'fluency':
        return isEnglish(locale) ? 'Fluency' : 'ความคล่อง';
      case 'confidence':
        return isEnglish(locale) ? 'Confidence' : 'ความมั่นใจ';
      case 'vocabulary':
        return isEnglish(locale) ? 'Vocabulary' : 'คำศัพท์';
      case 'grammar':
        return isEnglish(locale) ? 'Grammar' : 'ไวยากรณ์';
      default:
        return key;
    }
  }

  static String speakingSkillInfo(String key, ContentLocale locale) {
    switch (key) {
      case 'pronunciation':
        return isEnglish(locale)
            ? 'How clearly Whisper recognized your words and how often live feedback flagged mispronunciation.'
            : 'ความชัดของคำที่ระบบรู้จักจากเสียงพูด และคำที่ถูกแจ้งว่าออกเสียงยังไม่ชัดระหว่างภารกิจ';
      case 'fluency':
        return isEnglish(locale)
            ? 'Fluency proxy: speaking pace (words per second), response time after the AI finishes, and how many prompts you attempted. True pause detection comes in a future update.'
            : 'ตัวชี้วัดความคล่อง (proxy): จังหวะพูด (คำ/วินาที) เวลาตอบหลัง AI พูดจบ และจำนวนครั้งที่ลองพูด — ยังไม่วัดช่วงหยุดคิดกลางประโยคในเวอร์ชันนี้';
      case 'confidence':
        return isEnglish(locale)
            ? 'Hint independence, unaided response rate (speaking on your own when prompted), spontaneous length on unaided turns, and how quickly you start responding after the AI finishes.'
            : 'การพึ่งพา Hint น้อยแค่ไหน อัตราการตอบด้วยตัวเองเมื่อถึง turn พูด ความยาวประโยคที่พูดเอง และความเร็วในการเริ่มตอบหลัง AI พูดจบ';
      case 'vocabulary':
        return isEnglish(locale)
            ? 'Word variety, topic relevance, and how specific your word choices were for the scenario.'
            : 'ความหลากหลายของคำ ความเกี่ยวข้องกับสถานการณ์ และความเฉพาะเจาะจงของคำที่เลือกใช้';
      case 'grammar':
        return isEnglish(locale)
            ? 'Grammar accuracy based on error counts in your spoken sentences.'
            : 'ความถูกต้องของไวยากรณ์จากจำนวนข้อผิดพลาดในประโยคที่พูด';
      default:
        return '';
    }
  }

  static String missionResultRetryCta(ContentLocale locale) =>
      isEnglish(locale) ? '🔄 Practice again' : '🔄 ซ้อมใหม่อีกรอบ';

  static String missionResultContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Keep going' : 'ลุยต่อ';

  static String missionCompleteTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'MISSION COMPLETE!' : 'ภารกิจสำเร็จ!';

  static String freeTalkCompleteTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'FREE TALK COMPLETE!' : 'คุยเสร็จแล้ว!';

  static String sessionScoreSummaryFallback(ContentLocale locale) =>
      isEnglish(locale)
          ? 'You handled the conversation really well!'
          : 'คุณคุยได้ดีมากเลย!';

  static String viewConversationTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'View Conversation' : 'ดูบทสนทนา';

  static String viewConversationSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Review your chat and learning moments'
          : 'ทบทวนบทสนทนาและจุดที่เรียนรู้';

  static String feedbackCategoryGreatSubtitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Greeting' : 'การทักทาย';

  static String feedbackCategoryAdjustSubtitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Natural expression' : 'การแสดงออก';

  static String feedbackCategoryPracticeSubtitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Vocabulary' : 'คำศัพท์';

  static String bananaSeedsLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Gems' : 'Gems';

  static String missionResultLoadFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Couldn’t load mission result: $error'
          : 'โหลดผลลัพธ์ mission ไม่สำเร็จ: $error';

  static String wordDifficultyHard(ContentLocale locale) =>
      isEnglish(locale) ? 'Hard' : 'ยาก';

  static String wordDifficultyMedium(ContentLocale locale) =>
      isEnglish(locale) ? 'Medium' : 'ปานกลาง';

  static String wordDifficultyEasy(ContentLocale locale) =>
      isEnglish(locale) ? 'Easy' : 'ง่าย';

  static String practiceAgainHint(ContentLocale locale) => isEnglish(locale)
      ? 'Practice Again to improve this word'
      : 'กดฝึกอีกครั้งเพื่อพัฒนาคำนี้';

  static String pronunciationIssuesCount(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? '$count word${count == 1 ? '' : 's'} to practice'
          : 'มี $count คำที่ควรฝึก';

  static String conversationEmpty(ContentLocale locale) => isEnglish(locale)
      ? 'No conversation saved for this session'
      : 'ไม่มีบทสนทนาที่บันทึกไว้สำหรับเซสชันนี้';

  static String youSpeakerLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'You' : 'คุณ';

  static String aiSpeakerLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'AI' : 'AI';

  static String trySayingLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Try saying:' : 'ลองพูด:';

  static String suggestionReasonLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Reason:' : 'เหตุผล:';

  static String adjustedVersionLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Adjusted:' : 'เวอร์ชันที่ปรับ:';

  static String chapterRewardLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Chapter Reward' : 'รางวัลบทเรียน';

  static String missionsInChapter(ContentLocale locale) =>
      isEnglish(locale) ? 'Missions in this Chapter' : 'ภารกิจในบทนี้';

  static String chapterCompleteMessage(ContentLocale locale) =>
      isEnglish(locale)
          ? "Great job! You've completed all missions."
          : 'เยี่ยมมาก! คุณทำภารกิจครบแล้ว';

  static String tryNextChapter(ContentLocale locale) =>
      isEnglish(locale) ? 'Try next chapter' : 'ลองบทถัดไป';

  static String chapterTag(int number, ContentLocale locale) =>
      isEnglish(locale) ? 'Chapter $number' : 'บทที่ $number';

  static String overallFeedbackLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Overall Feedback' : 'คำติชมโดยรวม';

  static String todayLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Today' : 'วันนี้';

  static String yesterdayLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Yesterday' : 'เมื่อวาน';

  static String daysAgoLabel(int days, ContentLocale locale) =>
      isEnglish(locale) ? '$days days ago' : '$days วันที่แล้ว';

  // --- Nav Bar ---

  static String navHome(ContentLocale locale) =>
      isEnglish(locale) ? 'Home' : 'หน้าหลัก';

  static String navMission(ContentLocale locale) =>
      isEnglish(locale) ? 'Mission' : 'ภารกิจ';

  static String navConversation(ContentLocale locale) =>
      isEnglish(locale) ? 'Conversation' : 'สนทนา';

  static String navGames(ContentLocale locale) =>
      isEnglish(locale) ? 'Games' : 'เกม';

  static String gamesSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Play and practice speaking'
      : 'เล่นเกม ฝึกพูดภาษาอังกฤษ';

  static String sayItChooseTopic(ContentLocale locale) =>
      isEnglish(locale) ? '— CHOOSE A TOPIC —' : '— เลือกหัวข้อ —';

  static String sayItTopicTime(ContentLocale locale, int minutes) =>
      isEnglish(locale) ? '⏰ $minutes min' : '⏰ $minutes นาที';

  static String sayItDiscovered(
    ContentLocale locale,
    int discovered,
    int total, {
    bool showStar = false,
  }) {
    final star = showStar ? ' ⭐' : '';
    return isEnglish(locale)
        ? '$discovered / $total discovered$star'
        : '$discovered / $total discovered$star';
  }

  static String sayItNewBadge(ContentLocale locale) =>
      isEnglish(locale) ? 'NEW' : 'ใหม่';

  static String sayItLockedBadge(ContentLocale locale) =>
      isEnglish(locale) ? 'Locked' : 'ล็อก';

  static String sayItTopicLocked(ContentLocale locale) =>
      isEnglish(locale) ? 'This topic is still locked' : 'หัวข้อนี้ยังล็อกอยู่';

  static String sayItTotalProgress(ContentLocale locale) =>
      isEnglish(locale) ? 'Total Progress' : 'ความคืบหน้ารวม';

  static String sayItTotalLearned(
    ContentLocale locale,
    int discovered,
    int total,
  ) =>
      isEnglish(locale)
          ? '$discovered / $total learned'
          : 'เรียนแล้ว $discovered / $total';

  static String sayItRewards(ContentLocale locale) =>
      isEnglish(locale) ? 'Rewards' : 'รางวัล';

  static String sayItTapToSpeak(ContentLocale locale) =>
      isEnglish(locale) ? 'Tap and hold to speak' : 'แตะค้างเพื่อพูด';

  static String sayItAskHint(ContentLocale locale) =>
      isEnglish(locale) ? 'Hint' : 'คำใบ้';

  static String explainItAskTip(ContentLocale locale) =>
      isEnglish(locale) ? 'Tip' : 'ทิป';

  static String sayItResultTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'ROUND COMPLETE!' : 'จบรอบแล้ว!';

  static String sayItResultPerfectTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'PERFECT!' : 'เพอร์เฟกต์!';

  static String explainItChooseTopic(ContentLocale locale) =>
      isEnglish(locale) ? 'Choose a topic' : 'เลือก Topic';

  static String explainItChooseTopicSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Practice rounds do not count on the Challenge leaderboard'
          : 'รอบฝึกไม่นับคะแนนบนกระดาน Challenge';

  static String explainItSelectTopicBtn(ContentLocale locale) =>
      isEnglish(locale) ? 'Choose a topic' : 'เลือก Topic';

  /// Intro hero tagline (Word Cards-style hub).
  static String explainItTagline(ContentLocale locale) => isEnglish(locale)
      ? 'Explain the word in English — without saying it'
      : 'อธิบายคำเป็นภาษาอังกฤษ โดยไม่พูดคำนั้น';

  static String explainItChallengeRow(ContentLocale locale) =>
      isEnglish(locale) ? 'Endless Challenge' : 'Endless Challenge';

  static String explainItBestPoints(ContentLocale locale, int best) =>
      isEnglish(locale) ? 'Best $best pts' : 'สถิติดีสุด $best คะแนน';

  static String explainItTopicCount(ContentLocale locale, int count) =>
      isEnglish(locale) ? '$count topics' : '$count หัวข้อ';

  static String explainItWordsProgress(
    ContentLocale locale,
    int done,
    int total,
  ) =>
      isEnglish(locale) ? '$done/$total words' : '$done/$total คำ';

  static String explainItRankA11y(ContentLocale locale, int? rank) =>
      rank == null
          ? (isEnglish(locale) ? 'Challenge ranking' : 'อันดับ Challenge')
          : (isEnglish(locale)
              ? 'Challenge rank $rank'
              : 'อันดับ Challenge ที่ $rank');

  static String explainItChallengeTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'CHALLENGE' : 'CHALLENGE';

  static String explainItChallengeSubtitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Beat your high score!' : 'ท้าทายสถิติสูงสุดของคุณ!';

  static String explainItBestScore(ContentLocale locale) =>
      isEnglish(locale) ? 'BEST SCORE' : 'BEST SCORE';

  static String explainItMyRank(ContentLocale locale) =>
      isEnglish(locale) ? 'MY RANK' : 'MY RANK';

  static String explainItPlay(ContentLocale locale) =>
      isEnglish(locale) ? 'PLAY' : 'PLAY';

  static String explainItMastered(
    ContentLocale locale,
    int mastered,
    int total,
  ) =>
      isEnglish(locale)
          ? '$mastered / $total mastered'
          : 'เก่งแล้ว $mastered / $total';

  static String explainItDifficultyEasy(ContentLocale locale) =>
      isEnglish(locale) ? 'Easy' : 'ง่าย';

  static String explainItDifficultyMedium(ContentLocale locale) =>
      isEnglish(locale) ? 'Medium' : 'ปานกลาง';

  static String explainItDifficultyHard(ContentLocale locale) =>
      isEnglish(locale) ? 'Hard' : 'ยาก';

  static String explainItQuestionOf(
    ContentLocale locale,
    int current,
    int total,
  ) =>
      isEnglish(locale)
          ? 'Question $current of $total'
          : 'ข้อ $current จาก $total';

  static String explainItScoreLabel(ContentLocale locale, int score) =>
      isEnglish(locale) ? 'Score: $score' : 'คะแนน: $score';

  static String explainItFreeReplay(ContentLocale locale) =>
      isEnglish(locale) ? 'Free replay' : 'เล่นซ้ำฟรี';

  static String explainItDiscovered(
    ContentLocale locale,
    int discovered,
    int total, {
    bool showStar = false,
  }) {
    final star = showStar ? ' ⭐' : '';
    return isEnglish(locale)
        ? '$discovered / $total explained$star'
        : '$discovered / $total อธิบายแล้ว$star';
  }

  static String explainItNewBadge(ContentLocale locale) =>
      isEnglish(locale) ? 'NEW' : 'ใหม่';

  static String explainItLockedBadge(ContentLocale locale) =>
      isEnglish(locale) ? 'Locked' : 'ล็อก';

  static String explainItTopicLocked(ContentLocale locale) =>
      isEnglish(locale) ? 'This topic is still locked' : 'หัวข้อนี้ยังล็อกอยู่';

  static String explainItExplainPrompt(ContentLocale locale) =>
      isEnglish(locale) ? 'Explain in English' : 'อธิบายเป็นภาษาอังกฤษ';

  static String explainItExplainWithoutWord(
    String targetEn,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Explain it without saying "$targetEn"'
          : 'อธิบายโดยไม่พูดว่า "$targetEn"';

  static String explainItTapToSpeak(ContentLocale locale) =>
      isEnglish(locale) ? 'Hold to explain' : 'กดค้างเพื่ออธิบาย';

  static String explainItChecking(ContentLocale locale) =>
      isEnglish(locale) ? 'Scoring...' : 'กำลังให้คะแนน...';

  static String explainItHintText(ContentLocale locale) => isEnglish(locale)
      ? '💡 What it does · what it looks like · where you use it'
      : '💡 ใช้ทำอะไร · หน้าตา · ใช้ที่ไหน';

  static String explainItSaidTargetWord(ContentLocale locale) =>
      isEnglish(locale) ? "Don't say the word!" : 'ห้ามพูดชื่อคำนั้น!';

  static String explainItResultTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'ROUND COMPLETE!' : 'จบรอบแล้ว!';

  static String explainItResultPerfectTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'PERFECT!' : 'เพอร์เฟกต์!';

  static String explainItAverageScore(ContentLocale locale, int score) =>
      isEnglish(locale) ? 'Average score: $score' : 'คะแนนเฉลี่ย: $score';

  static String explainItResultPassed(
    ContentLocale locale,
    int passed,
    int total,
  ) =>
      isEnglish(locale) ? '$passed / $total passed' : 'ผ่าน $passed / $total';

  static String explainItResultThisRound(ContentLocale locale, int count) =>
      isEnglish(locale)
          ? '+$count passed this round'
          : 'ผ่าน $count ข้อในรอบนี้';

  static String explainItLeaderboard(ContentLocale locale) =>
      isEnglish(locale) ? 'CHALLENGE LEADERBOARD' : 'กระดาน Challenge';

  static String explainItLeaderboardDemo(ContentLocale locale) =>
      isEnglish(locale) ? 'All-time · Top 10' : 'ตลอดกาล · Top 10';

  static String explainItYou(ContentLocale locale) =>
      isEnglish(locale) ? 'You' : 'คุณ';

  static String sayItPlayCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Play' : 'เล่น';

  static String newWordsStartCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Start' : 'เริ่ม';

  static String sayItQuestionsCount(ContentLocale locale, int count) =>
      isEnglish(locale) ? '$count questions' : '$count คำถาม';

  static String sayItContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ต่อไป';

  static String sayItResultDiscoveredLine(
    ContentLocale locale,
    int discovered,
    int total,
  ) =>
      isEnglish(locale)
          ? '$discovered / $total Discovered'
          : 'ค้นพบ $discovered / $total';

  static String sayItResultThisRound(ContentLocale locale, int gain) {
    if (gain <= 0) {
      return isEnglish(locale)
          ? 'No new sentences this round'
          : 'รอบนี้ไม่มีประโยคใหม่';
    }
    return isEnglish(locale)
        ? '+$gain new this round'
        : '+$gain ประโยคใหม่ในรอบนี้';
  }

  static String emojiSpeakIntroTagline(ContentLocale locale) =>
      isEnglish(locale)
          ? 'See the emoji, say the word!'
          : 'ดู Emoji แล้วพูดคำศัพท์!';

  static String emojiSpeakLeaderboard(ContentLocale locale) =>
      isEnglish(locale) ? 'Leaderboard' : 'Leaderboard';

  static String emojiSpeakWordsLearned(ContentLocale locale) =>
      isEnglish(locale) ? 'words learned' : 'คำที่เรียนแล้ว';

  static String emojiSpeakSwipeWorlds(ContentLocale locale) => isEnglish(locale)
      ? 'Slide to explore the map'
      : 'เลื่อนซ้าย-ขวาเพื่อสำรวจแผนที่';

  static String emojiSpeakEndlessTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'ENDLESS CHALLENGE' : 'ENDLESS CHALLENGE';

  static String emojiSpeakEndlessSubtitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Beat your high score!' : 'ท้าทายสถิติสูงสุดของคุณ!';

  static String emojiSpeakBestScore(ContentLocale locale) =>
      isEnglish(locale) ? 'BEST SCORE' : 'BEST SCORE';

  static String emojiSpeakMyRank(ContentLocale locale) =>
      isEnglish(locale) ? 'MY RANK' : 'MY RANK';

  static String emojiSpeakPlay(ContentLocale locale) =>
      isEnglish(locale) ? 'PLAY' : 'PLAY';

  static String emojiSpeakChallengeMode(ContentLocale locale) =>
      isEnglish(locale)
          ? '🔥 CHALLENGE MODE — No hints!'
          : '🔥 CHALLENGE MODE — ไม่มีคำใบ้!';

  static String emojiSpeakGameOver(ContentLocale locale) =>
      isEnglish(locale) ? 'GAME OVER' : 'GAME OVER';

  static String emojiSpeakYourScore(ContentLocale locale) =>
      isEnglish(locale) ? 'YOUR SCORE' : 'YOUR SCORE';

  static String emojiSpeakTimeUp(ContentLocale locale) =>
      isEnglish(locale) ? 'Time\'s up!' : 'หมดเวลา!';

  static String emojiSpeakNewHighScore(ContentLocale locale) =>
      isEnglish(locale) ? 'NEW BEST!' : 'NEW BEST!';

  static String emojiSpeakBestScoreTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'BEST' : 'BEST';

  static String emojiSpeakRankTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'RANK' : 'RANK';

  static String emojiSpeakBestScoreLabel(ContentLocale locale, int score) =>
      isEnglish(locale) ? 'Best: $score' : 'Best: $score';

  static String emojiSpeakPlayAgain(ContentLocale locale) =>
      isEnglish(locale) ? 'Play Again' : 'เล่นอีกครั้ง';

  static String emojiSpeakBackToHub(ContentLocale locale) =>
      isEnglish(locale) ? 'Back to Home' : 'กลับหน้าหลัก';

  static String emojiSpeakWeeklyLeaderboard(ContentLocale locale) =>
      isEnglish(locale) ? 'LEADERBOARD' : 'LEADERBOARD';

  static String emojiSpeakResetsIn(ContentLocale locale, String remaining) =>
      isEnglish(locale) ? 'Resets in $remaining' : 'รีเซ็ตใน $remaining';

  static String emojiSpeakYou(ContentLocale locale) =>
      isEnglish(locale) ? 'You' : 'คุณ';

  static String emojiSpeakLockedLevel(ContentLocale locale) =>
      isEnglish(locale) ? 'Level locked' : 'ด่านยังล็อกอยู่';

  static String wordCardsNewTag(ContentLocale locale) =>
      isEnglish(locale) ? 'NEW · Very easy' : 'NEW · ง่ายมาก';

  static String wordCardsTagline(ContentLocale locale) => isEnglish(locale)
      ? 'Remember the cards, then say the picked one'
      : 'จำการ์ด แล้วพูดคำของใบที่ถูกเลือก';

  static String wordCardsEndlessRow(ContentLocale locale) =>
      isEnglish(locale) ? 'Endless Challenge' : 'Endless Challenge';

  static String wordCardsBestWords(ContentLocale locale, int best) =>
      isEnglish(locale) ? 'Best $best words' : 'สถิติดีสุด $best คำ';

  static String wordCardsPackCount(ContentLocale locale, int count) =>
      isEnglish(locale) ? '$count packs' : '$count หมวด';

  static String wordCardsWordCount(ContentLocale locale, int count) =>
      isEnglish(locale) ? '$count words' : '$count คำ';

  static String wordCardsNewPack(ContentLocale locale) =>
      isEnglish(locale) ? 'New' : 'ใหม่';

  static String wordCardsRankA11y(ContentLocale locale, int? rank) => rank ==
          null
      ? (isEnglish(locale) ? 'Endless ranking' : 'อันดับ Endless')
      : (isEnglish(locale) ? 'Endless rank $rank' : 'อันดับ Endless ที่ $rank');

  static String wordCardsGroupLabel(ContentLocale locale, String groupTh) {
    if (!isEnglish(locale)) return groupTh;
    return switch (groupTh) {
      'เกี่ยวกับฉัน' => 'About Me',
      'ชีวิตประจำวัน' => 'Everyday Life',
      'เรื่องราว' => 'Stories',
      _ => 'Basics',
    };
  }

  static String wordCardsMemorise(ContentLocale locale, int count) =>
      isEnglish(locale)
          ? 'Remember these $count cards'
          : 'จำการ์ด $count ใบนี้';

  static String wordCardsTapToHear(ContentLocale locale) =>
      isEnglish(locale) ? 'Tap a card to hear it again' : 'แตะการ์ดเพื่อฟังซ้ำ';

  static String wordCardsReady(ContentLocale locale) =>
      isEnglish(locale) ? "Got it — let's go!" : 'จำได้แล้ว พร้อม!';

  static String wordCardsRemember(ContentLocale locale) =>
      isEnglish(locale) ? '🃏 Remember this one?' : '🃏 จำได้ไหม?';

  static String wordCardsSayEnglish(ContentLocale locale) =>
      isEnglish(locale) ? 'Say it in English' : 'พูดเป็นภาษาอังกฤษ';

  static String wordCardsCorrect(ContentLocale locale) =>
      isEnglish(locale) ? 'Correct!' : 'ถูกต้อง!';

  static String wordCardsMissed(ContentLocale locale) => isEnglish(locale)
      ? "That's okay — remember this word"
      : 'ไม่เป็นไร จำคำนี้ไว้นะ';

  static String wordCardsHearing(ContentLocale locale) =>
      isEnglish(locale) ? 'Hearing...' : 'กำลังฟัง...';

  static String wordCardsTryAgainHint(ContentLocale locale) =>
      isEnglish(locale) ? 'Almost! Try again' : 'เกือบแล้ว! ลองอีกครั้ง';

  static String wordCardsHoldSpeak(ContentLocale locale) =>
      isEnglish(locale) ? 'Hold and speak' : 'กดค้างแล้วพูด';

  static String wordCardsSttMiss(ContentLocale locale) => isEnglish(locale)
      ? "Didn't catch that — try again"
      : 'ไม่ได้ยินเสียง — ลองอีกครั้ง';

  static String wordCardsPackMissing(ContentLocale locale) =>
      isEnglish(locale) ? "Can't find this pack" : 'ไม่พบหมวดนี้';

  static String wordCardsReviewChip(ContentLocale locale) =>
      isEnglish(locale) ? '🃏 WORD REVIEW' : '🃏 ทวนคำศัพท์';

  static String wordCardsScore(ContentLocale locale, int score) =>
      isEnglish(locale) ? 'Score $score' : 'คะแนน $score';

  static String wordCardsResultAll(ContentLocale locale) =>
      isEnglish(locale) ? 'You said all the words!' : 'พูดได้ทุกคำเลย!';

  static String wordCardsResultPartial(
    ContentLocale locale,
    int correct,
    int total,
  ) =>
      isEnglish(locale)
          ? 'You got $correct out of $total'
          : 'พูดได้ $correct จาก $total คำ';

  static String wordCardsResultEndless(
    ContentLocale locale, {
    required int correct,
    required bool newBest,
  }) {
    if (newBest) {
      return isEnglish(locale)
          ? 'New best! You said $correct words'
          : 'สถิติใหม่! พูดถูก $correct คำ';
    }
    return isEnglish(locale) ? 'You said $correct words' : 'พูดถูก $correct คำ';
  }

  static String wordCardsWeeklyRank(ContentLocale locale, int rank) =>
      isEnglish(locale)
          ? '🏆 All-time rank: $rank'
          : '🏆 อันดับตลอดกาลที่ $rank';

  static String wordCardsYourWords(ContentLocale locale) =>
      isEnglish(locale) ? 'Your words' : 'คำของคุณ';

  static String wordCardsContinue(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ต่อไป';

  static String wordCardsLeaderboardTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'LEADERBOARD' : 'LEADERBOARD';

  static String wordCardsLeaderboardDemo(ContentLocale locale) =>
      isEnglish(locale) ? 'All-time · Top 10' : 'ตลอดกาล · Top 10';

  static String wordCardsLeaderboardEmpty(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Be the first on the board!'
          : 'เป็นคนแรกบนกระดานเลย!';

  static String wordCardsLeaderboardLoadError(ContentLocale locale) =>
      isEnglish(locale)
          ? "Couldn't load the ranking — try again"
          : 'โหลดอันดับไม่ได้ — ลองใหม่อีกครั้ง';

  static String wordCardsLeaderboardPlayHint(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Play Endless to get on the board'
          : 'เล่น Endless เพื่อติดอันดับ';

  static String wordCardsRetry(ContentLocale locale) =>
      isEnglish(locale) ? 'Try again' : 'ลองอีกครั้ง';

  static String wordCardsReviewEmpty(ContentLocale locale) => isEnglish(locale)
      ? 'No words to review in this chapter yet'
      : 'ยังไม่มีคำศัพท์สำหรับทวนในบทนี้';

  static String wordCardsReviewLoadError(ContentLocale locale) =>
      isEnglish(locale)
          ? "Couldn't load the words — try again"
          : 'โหลดคำศัพท์ไม่ได้ — ลองอีกครั้ง';

  static String missionSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Practice real conversations'
      : 'ฝึกสนทนาในสถานการณ์จริง';

  static String conversationPracticeEmptyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'No conversations yet' : 'ยังไม่มีบทสนทนา';

  static String conversationPracticeEmptyBody(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Business conversations will show up here soon.'
          : 'บทสนทนาคอร์สธุรกิจจะมาอยู่ตรงนี้เร็วๆ นี้';

  static String conversationScenariosSectionTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Practice from scenarios' : 'ฝึกจากสถานการณ์';

  static String speakTodayCardTitle(ContentLocale locale) => 'Speak Today';

  static String speakTodayCardSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Speak 1 sentence today · 30 seconds'
          : 'พูด 1 ประโยควันนี้ · 30 วินาที';

  static String liveTalkSectionTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Live Talk' : 'Live Talk';

  static String liveTalkViewAll(ContentLocale locale) =>
      isEnglish(locale) ? 'See all' : 'ดูทั้งหมด';

  static String liveTalkCreate(ContentLocale locale) =>
      isEnglish(locale) ? 'Create' : 'สร้าง';

  static String liveTalkCreateTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Create Live' : 'สร้าง Live';

  static String liveTalkTopicField(ContentLocale locale) =>
      isEnglish(locale) ? 'Topic' : 'หัวข้อ Live';

  static String liveTalkLevelField(ContentLocale locale) =>
      isEnglish(locale) ? 'Who can speak' : 'ระดับที่เหมาะสม';

  static String liveTalkLevelA1(ContentLocale locale) =>
      isEnglish(locale) ? 'A1 and up' : 'A1 ขึ้นไป';

  static String liveTalkLevelA2(ContentLocale locale) =>
      isEnglish(locale) ? 'A2 and up' : 'A2 ขึ้นไป';

  static String liveTalkLevelEveryone(ContentLocale locale) =>
      isEnglish(locale) ? 'Everyone' : 'ทุกคน';

  static String liveTalkLevelLabel(ContentLocale locale, String minSpeakLevel) {
    switch (minSpeakLevel) {
      case 'a2':
        return liveTalkLevelA2(locale);
      case 'listen_all':
        return liveTalkLevelEveryone(locale);
      default:
        return liveTalkLevelA1(locale);
    }
  }

  static String liveTalkDescriptionField(ContentLocale locale) =>
      isEnglish(locale) ? 'Description (optional)' : 'คำอธิบาย (ไม่บังคับ)';

  static String liveTalkStart(ContentLocale locale) =>
      isEnglish(locale) ? 'Go live' : 'เริ่ม Live';

  static String liveTalkJoinTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Join Live' : 'เข้าร่วม Live';

  static String liveTalkJoinSpeak(ContentLocale locale) =>
      isEnglish(locale) ? 'Speak' : 'เข้าพูด';

  static String liveTalkJoinListen(ContentLocale locale) =>
      isEnglish(locale) ? 'Listen' : 'เข้าฟัง';

  static String liveTalkEmpty(ContentLocale locale) =>
      isEnglish(locale) ? 'No live rooms yet' : 'ยังไม่มีห้อง Live';

  static String liveTalkFull(ContentLocale locale) =>
      isEnglish(locale) ? 'Full' : 'เต็ม';

  static String liveTalkHost(ContentLocale locale) =>
      isEnglish(locale) ? 'HOST' : 'HOST';

  static String liveTalkLiveNow(ContentLocale locale, int count) =>
      isEnglish(locale) ? 'LIVE · $count rooms' : 'กำลัง LIVE · $count ห้อง';

  static String liveTalkMicOn(ContentLocale locale) =>
      isEnglish(locale) ? 'Mute' : 'ปิดไมค์';

  static String liveTalkMicOff(ContentLocale locale) =>
      isEnglish(locale) ? 'Unmute' : 'เปิดไมค์';

  static String liveTalkGoListen(ContentLocale locale) =>
      isEnglish(locale) ? 'Listen' : 'ไปฟัง';

  static String liveTalkGoSpeak(ContentLocale locale) =>
      isEnglish(locale) ? 'Speak now' : 'ขึ้นพูดทันที';

  static String liveTalkLeave(ContentLocale locale) =>
      isEnglish(locale) ? 'Leave' : 'ออก';

  static String liveTalkEndTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'End this live talk?' : 'จบ Live นี้?';

  static String liveTalkEndBody(ContentLocale locale) => isEnglish(locale)
      ? 'You’re the host. If you leave, the live talk ends for everyone in the room.'
      : 'คุณเป็นโฮสต์ ถ้าออก Live จะจบสำหรับทุกคนในห้อง';

  static String liveTalkLeaveTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Leave Live Talk?' : 'ออกจาก Live Talk?';

  static String liveTalkLeaveRatingAsk(ContentLocale locale) =>
      isEnglish(locale) ? 'How was this conversation?' : 'คุยกันเป็นยังไงบ้าง?';

  static String liveTalkLeaveDownHint(ContentLocale locale) => isEnglish(locale)
      ? 'What went wrong? (optional)'
      : 'มีอะไรไม่โอเคไหม? (ไม่บังคับ)';

  static String liveTalkLeaveSpeakerBody(ContentLocale locale) => isEnglish(
          locale)
      ? 'You’ll leave the stage. You can come back while there’s a free seat.'
      : 'คุณจะออกจากวงคุย กลับมาพูดได้อีกถ้ายังมีที่ว่าง';

  static String liveTalkLeaveListenerBody(ContentLocale locale) =>
      isEnglish(locale)
          ? 'You can come back and listen any time while it’s live.'
          : 'กลับมาฟังได้ทุกเมื่อ ระหว่างที่ยัง Live อยู่';

  static String liveTalkLeaveConfirm(ContentLocale locale) =>
      isEnglish(locale) ? 'Leave Room' : 'ออกจากห้อง';

  static String liveTalkLeaveStay(ContentLocale locale) =>
      isEnglish(locale) ? 'Stay' : 'อยู่ต่อ';

  static String liveTalkEndConfirm(ContentLocale locale) =>
      isEnglish(locale) ? 'End live talk' : 'จบ Live';

  static String liveTalkEndCancel(ContentLocale locale) =>
      isEnglish(locale) ? 'Cancel' : 'ยกเลิก';

  static String liveTalkEmptySeat(ContentLocale locale) =>
      isEnglish(locale) ? 'Open' : 'ว่าง';

  static String liveTalkListeners(ContentLocale locale) =>
      isEnglish(locale) ? 'Listeners' : 'ผู้ฟัง';

  static String liveTalkSpeakers(ContentLocale locale) =>
      isEnglish(locale) ? 'Speakers' : 'ผู้พูด';

  static String liveTalkHostMute(ContentLocale locale) =>
      isEnglish(locale) ? 'Mute mic' : 'ปิดไมค์';

  static String liveTalkHostUnmute(ContentLocale locale) =>
      isEnglish(locale) ? 'Unmute mic' : 'เปิดไมค์ให้';

  static String liveTalkHostKick(ContentLocale locale) =>
      isEnglish(locale) ? 'Remove from room' : 'เตะออกจากห้อง';

  static String liveTalkHostKickConfirm(ContentLocale locale, String name) =>
      isEnglish(locale)
          ? 'Remove $name from this live?'
          : 'เตะ $name ออกจาก Live นี้?';

  static String liveTalkHostKickBody(ContentLocale locale) => isEnglish(locale)
      ? 'They won’t be able to rejoin this room.'
      : 'คนนี้จะเข้าห้องนี้อีกไม่ได้';

  static String liveTalkRemovedByHost(ContentLocale locale) => isEnglish(locale)
      ? 'The host removed you from this live'
      : 'โฮสต์เตะคุณออกจาก Live นี้แล้ว';

  static String liveTalkMutedByHost(ContentLocale locale) =>
      isEnglish(locale) ? 'The host muted your mic' : 'โฮสต์ปิดไมค์คุณแล้ว';

  static String liveTalkJoinKicked(ContentLocale locale) => isEnglish(locale)
      ? 'The host removed you from this room'
      : 'โฮสต์เตะคุณออกจากห้องนี้แล้ว';

  static String liveTalkJoinListenerFull(ContentLocale locale) =>
      isEnglish(locale) ? 'This live is full of listeners' : 'ผู้ฟังเต็มแล้ว';

  static String conversationCategoryAll(ContentLocale locale) =>
      isEnglish(locale) ? 'All' : 'ทั้งหมด';

  static String conversationCategoryFoundation(ContentLocale locale) =>
      isEnglish(locale) ? 'Foundation' : 'รากฐาน';

  static String missionChaptersSectionTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Chapters' : 'บทภารกิจ';

  static String navTrainingRoom(ContentLocale locale) =>
      isEnglish(locale) ? 'Training Room' : 'ห้องฝึก';

  static String navLearn(ContentLocale locale) =>
      isEnglish(locale) ? 'Journey' : 'เส้นทาง';

  static String navGrowth(ContentLocale locale) =>
      isEnglish(locale) ? 'Growth' : 'เติบโต';

  /// @deprecated Use [navGrowth] — kept as alias for older call sites.
  static String navMyJourney(ContentLocale locale) => navGrowth(locale);

  static String learnSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Easy learning, better every day'
      : 'เรียนรู้ง่ายๆ เก่งขึ้นทุกวัน';

  static String freeTalkBannerTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Chat with Teacher B' : 'คุยกับครูพี่บี';

  static String freeTalkBannerBody(ContentLocale locale) => isEnglish(locale)
      ? 'Talk about anything with Teacher B.'
      : 'คุยได้ทุกเรื่องกับครูพี่บี';

  static String freeTalkBannerCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Chat now' : 'คุยเลย';

  static String freeTalkCostLine(ContentLocale locale) => isEnglish(locale)
      ? 'Uses 1 banana per 5-minute chat'
      : 'ใช้ 1 กล้วยต่อการคุย 5 นาที';

  static String freeTalkCoverEyebrow(ContentLocale locale) =>
      isEnglish(locale) ? 'Free talk' : 'Free talk';

  static String freeTalkCoverHeadline(ContentLocale locale) =>
      isEnglish(locale) ? 'Talk freely with Teacher B.' : 'คุยเล่นกับครูพี่บี';

  static String freeTalkCoverTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Free Talk' : 'คุยอิสระ';

  static String freeTalkCoverSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Practice speaking freely with Teacher B.'
      : 'ฝึกพูดอิสระกับครูพี่บี';

  static String freeTalkStartLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Start chatting' : 'เริ่มคุยเลย';

  static String freeTalkLevelSectionTitle(ContentLocale locale) =>
      isEnglish(locale) ? '1. Language level' : '1. ระดับภาษา';

  static String freeTalkLevelSectionSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Teacher B will match your English level'
          : 'ครูพี่บีจะใช้ภาษาอังกฤษในระดับที่เหมาะกับคุณ';

  static String freeTalkLevelEasyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Easy' : 'Easy';

  static String freeTalkLevelEasySubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Best for beginners · more Thai · English ~30–40%'
          : 'แนะนำสำหรับมือใหม่ · พูดไทยเยอะ · อังกฤษประมาณ 30–40%';

  static String freeTalkLevelBalancedTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Balanced' : 'Balanced';

  static String freeTalkLevelBalancedSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Mix Thai & English · English ~60–70%'
          : 'ไทยและอังกฤษสลับกัน · อังกฤษประมาณ 60–70%';

  static String freeTalkLevelRecommended(ContentLocale locale) =>
      isEnglish(locale) ? 'Recommended' : 'แนะนำ';

  static String freeTalkLevelEnglishOnlyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'English Only' : 'English Only';

  static String freeTalkLevelEnglishOnlySubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Full English · for confident speakers'
          : 'พูดอังกฤษทั้งหมด · เหมาะสำหรับคนที่มั่นใจแล้ว';

  static String freeTalkChatTitle(ContentLocale locale) =>
      isEnglish(locale) ? '💬 Free Talk' : '💬 คุยเล่นกับครูพี่บี';

  static String freeTalkDurationSectionTitle(ContentLocale locale) =>
      isEnglish(locale) ? '2. Duration' : '2. ระยะเวลา';

  static String freeTalkDurationSectionSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Choose how long you want to talk with Teacher B'
          : 'เลือกเวลาที่คุณต้องการคุยกับครูพี่บี';

  static String freeTalkDurationMinutes(int minutes, ContentLocale locale) =>
      isEnglish(locale) ? '$minutes min' : '$minutes นาที';

  static String freeTalkPrivacyNote(ContentLocale locale) => isEnglish(locale)
      ? 'Conversations are kept private and secure'
      : 'การสนทนาจะถูกเก็บเป็นส่วนตัวและปลอดภัย';

  static String learnBrowseChapters(ContentLocale locale) =>
      isEnglish(locale) ? 'Browse Chapters' : 'เลือกหมวดบทเรียน';

  static String learnLessonsSectionTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'My Path' : 'เส้นทางของฉัน';

  /// Short Learn course names (dropdown + picker).
  static String learnCourseTabLabel(String courseId, ContentLocale locale) {
    final en = isEnglish(locale);
    switch (courseId) {
      case 'basics':
        return en ? 'Foundation' : 'รากฐาน';
      case 'everyday_english':
        return en ? 'Adventure' : 'ผจญภัย';
      case 'pronunciation':
        return en ? 'Pronunciation' : 'การออกเสียง';
      case 'business_english':
        return en ? 'Business' : 'ธุรกิจ';
      default:
        return learnCategoryTitle(courseId, locale);
    }
  }

  static String learnCoursePickerTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Choose a course' : 'เลือกคอร์ส';

  static String learnCoursePickerSubtitle(
    String courseId,
    ContentLocale locale,
  ) {
    final en = isEnglish(locale);
    switch (courseId) {
      case 'basics':
        return en ? 'A1 · Build your basics' : 'A1 · สร้างพื้นฐาน';
      case 'everyday_english':
        return en ? 'A2 · Real-life situations' : 'A2 · สถานการณ์จริง';
      case 'pronunciation':
        return en ? 'Speak more clearly' : 'พูดให้ชัดขึ้น';
      case 'business_english':
        return en ? 'B1 · Work and meetings' : 'B1 · ที่ทำงานและการประชุม';
      default:
        return learnCategoryDescription(courseId, locale);
    }
  }

  /// Emoji for Learn course picker (matches [learnCategories]).
  static String learnCourseTabEmoji(String courseId) {
    switch (courseId) {
      case 'basics':
        return '🌱';
      case 'everyday_english':
        return '🌍';
      case 'pronunciation':
        return '🎯';
      case 'business_english':
        return '💼';
      case 'grammar':
        return '✏️';
      default:
        return '📖';
    }
  }

  static String learnChapterBasics(ContentLocale locale) =>
      isEnglish(locale) ? 'Foundations' : 'รากฐาน';

  static String learnChapterEverydayEnglish(ContentLocale locale) =>
      isEnglish(locale) ? 'English Adventure' : 'ผจญภัยภาษาอังกฤษ';

  static String learnChapterPronunciation(ContentLocale locale) =>
      isEnglish(locale) ? 'Pronunciation' : 'การออกเสียง';

  static String learnBasicsSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Build your speaking foundation.'
      : 'สร้างรากฐานการพูดของคุณ';

  static String learnEverydayEnglishSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Practice English in real-life situations.'
          : 'ฝึกภาษาอังกฤษในสถานการณ์จริง';

  static String learnPronunciationSubtitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Practice speaking clearly' : 'ฝึกออกเสียงให้ชัด';

  static String learnBackToChapterLabel(
      String chapterId, ContentLocale locale) {
    switch (chapterId) {
      case 'everyday_english':
        return isEnglish(locale)
            ? 'Back to English Adventure'
            : 'กลับไปผจญภัยภาษาอังกฤษ';
      case 'pronunciation':
        return isEnglish(locale)
            ? 'Back to Pronunciation'
            : 'กลับไปการออกเสียง';
      case 'basics':
      default:
        return learnBackToBasicsLabel(locale);
    }
  }

  static String learnBackToLearnLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Back to home' : 'กลับหน้าหลัก';
  static String learnAllLessons(ContentLocale locale) =>
      isEnglish(locale) ? 'All Lessons' : 'บทเรียนทั้งหมด';

  static String learnSectionLessons(ContentLocale locale) =>
      isEnglish(locale) ? 'Lessons' : 'บทเรียน';

  static String learnSectionChapterReview(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson Summary' : 'สรุปบทเรียน';

  static String learnSectionChapterReviewSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Summarize everything you learned'
          : 'สรุปทุกอย่างที่เรียนมา';

  static String learnSectionChallengeMissions(ContentLocale locale) =>
      isEnglish(locale) ? 'Challenge Missions' : 'ภารกิจท้าทาย';

  static String learnWorldLockedLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Locked' : 'ล็อกอยู่';

  static String learnWorldUnlockByCompletingPrevious({
    required ContentLocale locale,
    required String previousWorldTitle,
    required int lessonCount,
  }) {
    if (isEnglish(locale)) {
      return 'Complete all $lessonCount lessons in\n$previousWorldTitle to unlock.';
    }
    return 'เรียนให้ครบ $lessonCount บทใน\n$previousWorldTitle เพื่อปลดล็อก';
  }

  static String learnUnlockAfterAllLessons(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Unlock after completing all lessons.'
          : 'ปลดล็อกเมื่อเรียนจบบทเรียนทั้งหมด';

  static String learnUnlockAfterChapterReview(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Unlock after Lesson Summary.'
          : 'ปลดล็อกเมื่อเรียนจบสรุปบทเรียน';

  static String lessonLeaveTitle(ContentLocale locale) => 'Leave this lesson?';

  static String lessonLeaveUnderstoodTitle(ContentLocale locale) =>
      'I already know this';

  static String lessonLeaveExitTitle(ContentLocale locale) => 'Leave lesson';

  static String lessonLeaveStay(ContentLocale locale) => 'Keep learning';

  static String lessonEndButton(ContentLocale locale) => 'Leave';

  static String uiV2Leave(ContentLocale locale) =>
      isEnglish(locale) ? 'Leave' : 'ออก';

  static String learnContinueLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'เรียนต่อ';

  static String learnContinueLearning(ContentLocale locale) =>
      isEnglish(locale) ? 'CONTINUE LEARNING' : 'เรียนต่อ';

  static String learnContinueLearningLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue Learning' : 'เรียนต่อ';

  static String learnCourseContinueEyebrow(ContentLocale locale) =>
      isEnglish(locale) ? 'Resume lesson' : 'กลับมาเรียนต่อ';

  static String learnCourseNextUpEyebrow(ContentLocale locale) =>
      isEnglish(locale) ? 'Next up' : 'บทถัดไป';

  static String learnSeeAllLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'See all' : 'ดูทั้งหมด';

  static String learnBeginnerLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Beginner' : 'เริ่มต้น';

  static String learnLessonsCompletedLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Lessons Completed' : 'บทเรียนที่จบแล้ว';

  static String learnInProgress(ContentLocale locale) =>
      isEnglish(locale) ? 'Current Mission' : 'ภารกิจปัจจุบัน';

  static String learnProgressLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Progress' : 'ความคืบหน้า';

  static String learnLessonCount(int count, ContentLocale locale) =>
      isEnglish(locale) ? '$count Lessons' : '$count บทเรียน';

  static String learnMinutes(int minutes, ContentLocale locale) =>
      isEnglish(locale) ? '$minutes min' : '$minutes น.';

  static String learnSeconds(int seconds, ContentLocale locale) =>
      isEnglish(locale) ? '$seconds sec' : '$seconds วิ';

  /// Prefers seconds when set (mini-games); otherwise minutes.
  static String learnEstimatedDuration({
    required int estimatedMinutes,
    int? estimatedSeconds,
    required ContentLocale locale,
  }) {
    if (estimatedSeconds != null) {
      return learnSeconds(estimatedSeconds, locale);
    }
    return learnMinutes(estimatedMinutes, locale);
  }

  static String learnDurationRange(
    int minMinutes,
    int maxMinutes,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? '$minMinutes–$maxMinutes min'
          : '$minMinutes–$maxMinutes นาที';

  static String learnTodaysPhrasesLabel(ContentLocale locale) =>
      isEnglish(locale) ? "Today's Phrases" : 'วลีวันนี้';

  static String learnPhrasesYouWillLearnLabel(ContentLocale locale) =>
      isEnglish(locale) ? "Phrases you'll learn" : 'ประโยคที่คุณจะได้เรียนรู้';

  static String learnLessonGoalSectionLabel(ContentLocale locale) =>
      isEnglish(locale) ? "🎯 What you'll do today" : '🎯 วันนี้คุณจะทำได้';

  static String learnEasyLevelLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Easy' : 'ระดับง่าย';

  static String learnStartLessonLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Start Lesson' : 'เริ่มบทเรียน';

  static String learnStartLessonWithCost(
          int bananaCost, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Start lesson ($bananaCost banana)'
          : 'เริ่มบทเรียน (ใช้ $bananaCost กล้วย)';

  static String learnReviewLessonLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Review' : 'ทบทวน';

  static String learnReviewLessonWithCost(
          int bananaCost, ContentLocale locale) =>
      bananaCost <= 0
          ? learnReviewLessonLabel(locale)
          : isEnglish(locale)
              ? 'Review ($bananaCost banana)'
              : 'ทบทวน (ใช้ $bananaCost กล้วย)';

  static String streakMilestoneBonus(
          int days, int seeds, ContentLocale locale) =>
      isEnglish(locale)
          ? '+$seeds Gems for a $days-day streak'
          : 'streak $days วัน ได้ +$seeds Gems';

  static String learnLessonLockedLabel(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Complete the previous lesson to unlock this one'
          : 'เรียนบทก่อนหน้าให้จบก่อน ถึงจะปลดล็อกบทนี้';

  static String learnLessonLockedShortLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Locked' : 'ล็อก';

  static String learnLessonRewardPreview(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson reward' : 'รางวัลเมื่อจบบทเรียน';

  static String learnLessonRewardXp(int xp, ContentLocale locale) =>
      isEnglish(locale) ? '+$xp XP' : '+$xp XP';

  static String learnLessonRewardSeeds(int seeds, ContentLocale locale) =>
      isEnglish(locale) ? '+$seeds Gems' : '+$seeds Gems';

  static String learnComingSoonLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Coming soon' : 'เร็วๆ นี้';

  static String learnLessonCompleteRibbon(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson complete!' : 'บทเรียนสำเร็จ!';

  static String learnTodayYouLearnedLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Today you learned' : 'วันนี้คุณเรียนรู้';

  static String learnLessonPraiseTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Great job!' : 'เยี่ยมมากเลยครับ!';

  static String learnLessonPraiseBody(ContentLocale locale) => isEnglish(locale)
      ? "You did really well and you're ready to use more English."
      : 'คุณทำได้ดีมาก และพร้อมใช้ภาษาอังกฤษมากขึ้นแล้ว 🥳';

  static String learnContinueLearningCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Next lesson' : 'ไปบทถัดไป';

  /// When there is no next lesson card (e.g. end of chapter).
  static String learnContinueAnywayCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ไปต่อเลย';

  static String learnAgainCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Learn again' : 'เรียนอีกครั้ง';

  static String learnStartMissionCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Start Mission' : 'เริ่มภารกิจ';

  static String learnRecommendedMissionLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Recommended mission' : 'ภารกิจแนะนำ';

  static String learnRecommendedMissionCta(ContentLocale locale) =>
      learnRecommendedMissionLabel(locale);

  static String learnContinueToLessonCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue to Lesson' : 'ไปบทเรียนถัดไป';

  static String learnBackToBasicsLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Back to Foundations' : 'กลับไปรากฐาน';

  static String learnNextLessonLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Next lesson' : 'บทเรียนถัดไป';

  static String learnLessonMeta(
    int number,
    int total,
    int minutes,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Lesson $number of $total • $minutes min'
          : 'บทที่ $number จาก $total • $minutes นาที';

  static String learnCategoryTitle(String id, ContentLocale locale) {
    final en = isEnglish(locale);
    switch (id) {
      case 'basics':
        return en ? 'Foundations' : 'รากฐาน';
      case 'everyday_english':
        return en ? 'English Adventure' : 'ผจญภัยภาษาอังกฤษ';
      case 'business_english':
        return en ? 'Business English' : 'ภาษาอังกฤษธุรกิจ';
      case 'speaking':
        return en ? 'Speaking' : 'การพูด';
      case 'grammar':
        return en ? 'Grammar' : 'ไวยากรณ์';
      case 'pronunciation':
        return en ? 'Pronunciation' : 'การออกเสียง';
      case 'vocabulary':
        return en ? 'Vocabulary' : 'คำศัพท์';
      default:
        return id;
    }
  }

  static String learnCategoryDescription(String id, ContentLocale locale) {
    final en = isEnglish(locale);
    switch (id) {
      case 'basics':
        return en
            ? 'Build your speaking foundation.'
            : 'สร้างรากฐานการพูดของคุณ';
      case 'everyday_english':
        return en
            ? 'Practice English in real-life situations.'
            : 'ฝึกภาษาอังกฤษในสถานการณ์จริง';
      case 'business_english':
        return en
            ? 'Speak confidently at work and meetings'
            : 'พูดมั่นใจในที่ทำงานและการประชุม';
      case 'speaking':
        return en
            ? 'Build confidence in everyday conversation'
            : 'สร้างความมั่นใจในการสนทนาประจำวัน';
      case 'grammar':
        return en
            ? 'Master sentence structure and rules'
            : 'ฝึกโครงสร้างประโยคและไวยากรณ์';
      case 'pronunciation':
        return en ? 'Practice speaking clearly' : 'ฝึกออกเสียงให้ชัด';
      case 'vocabulary':
        return en
            ? 'Expand your word bank step by step'
            : 'ขยายคลังคำศัพท์ทีละขั้น';
      default:
        return '';
    }
  }

  static String learnLessonTitle(String id, ContentLocale locale) {
    final en = isEnglish(locale);
    switch (id) {
      case 'greetings':
        return en ? 'Greetings' : 'การทักทาย';
      case 'introductions':
        return en ? 'Introductions' : 'การแนะนำตัว';
      case 'talking_about_people':
      case 'meet_people':
        return en ? 'Talking About Yourself' : 'พูดเกี่ยวกับตัวเอง';
      case 'talk_about_groups':
        return en ? 'Talking About People & Things' : 'พูดถึงคนอื่นและสิ่งของ';
      case 'likes_dislikes':
        return en ? 'Likes & Dislikes' : 'ชอบและไม่ชอบ';
      case 'wants_needs':
        return en ? 'Wants & Needs' : 'อยากได้และความจำเป็น';
      case 'can_cant':
        return en ? "Can & Can't" : 'ความสามารถ';
      case 'asking_for_help':
        return en ? 'Asking for Help' : 'ขอความช่วยเหลือ';
      case 'have_has':
        return en ? 'Wants & Needs' : 'อยากได้และความจำเป็น';
      case 'everyday_sentences':
        return en ? 'Everyday Sentences' : 'ประโยคในชีวิตประจำวัน';
      case 'numbers':
        return en ? 'Numbers' : 'ตัวเลข';
      case 'everyday_numbers':
        return en ? 'More Numbers' : 'ตัวเลขเพิ่มเติม';
      case 'telling_time':
        return en ? 'Time' : 'เวลา';
      case 'days_of_week':
        return en ? 'Days of the Week' : 'วันในสัปดาห์';
      case 'dates_days':
        return en ? 'Dates & Calendar' : 'วันที่และปฏิทิน';
      case 'weather':
        return en ? 'Weather' : 'สภาพอากาศ';
      case 'polite_expressions':
        return en ? 'Polite Expressions' : 'คำสุภาพ';
      case 'yes_no_maybe':
        return en ? 'Yes, No & Basics' : 'ใช่ ไม่ และพื้นฐาน';
      case 'asking_questions':
        return en ? 'Simple Questions' : 'คำถามง่ายๆ';
      case 'directions':
        return en ? 'Directions' : 'การบอกทาง';
      case 'money_prices':
        return en ? 'Money & Prices' : 'เงินและราคา';
      case 'shopping_basics':
        return en ? 'Shopping Basics' : 'การซื้อของเบื้องต้น';
      case 'ee_about_me_family':
        return en ? 'Family' : 'ครอบครัว';
      case 'ee_about_me_daily_routine':
        return en ? 'Daily Routine' : 'กิจวัตรประจำวัน';
      case 'ee_about_me_friends':
        return en ? 'Friends & Social' : 'เพื่อนและสังคม';
      case 'ee_about_me_people':
        return en ? 'People in My Life' : 'คนในชีวิตฉัน';
      case 'ee_about_me_food':
        return en ? 'Food & Drinks' : 'อาหารและเครื่องดื่ม';
      case 'ee_about_me_home':
        return en ? 'Home' : 'บ้าน';
      case 'ee_about_me_work_school':
        return en ? 'Work & School' : 'งานและการเรียน';
      case 'ee_about_me_hobbies':
        return en ? 'Hobbies' : 'งานอดิเรก';
      case 'ee_about_me_pets':
        return en ? 'Pets' : 'สัตว์เลี้ยง';
      case 'ee_about_me_weather':
        return en ? 'Weather' : 'สภาพอากาศ';
      case 'ee_about_me_favorites':
        return en ? 'Favorites' : 'เรื่องของโปรด';
      case 'ee_about_me_review':
        return en ? 'Lesson Summary' : 'สรุปบทเรียน';
      case 'ee_around_town_shopping':
        return en ? 'Shopping' : 'ซื้อของ';
      case 'ee_around_town_restaurant':
        return en ? 'Restaurant' : 'ร้านอาหาร';
      case 'ee_around_town_coffee':
        return en ? 'Coffee Shop' : 'ร้านกาแฟ';
      case 'ee_around_town_convenience':
        return en ? 'Explore the City' : 'สำรวจเมือง';
      case 'ee_around_town_transport':
        return en ? 'Transportation' : 'การเดินทาง';
      case 'ee_around_town_smart_shopper':
        return en ? 'Smart Shopper' : 'ช้อปเปรียบเทียบ';
      case 'ee_around_town_hotel':
        return en ? 'Hotel' : 'โรงแรม';
      case 'ee_around_town_airport':
        return en ? 'Airport' : 'สนามบิน';
      case 'ee_around_town_pharmacy':
        return en ? 'Pharmacy' : 'ร้านยา';
      case 'ee_around_town_survival':
        return en ? 'Survival English' : 'เอาตัวรอด';
      case 'ee_around_town_review':
        return en ? 'Lesson Summary' : 'สรุปบทเรียน';
      case 'ee_stories_yesterday':
        return en ? 'Yesterday' : 'เมื่อวาน';
      case 'ee_stories_last_weekend':
        return en ? 'Last Weekend' : 'สุดสัปดาห์ที่แล้ว';
      case 'ee_stories_vacation':
        return en ? 'Vacation' : 'ท่องเที่ยว';
      case 'ee_stories_birthday':
        return en ? 'Birthday' : 'วันเกิด';
      case 'ee_stories_school':
        return en ? 'School Memories' : 'ความทรงจำโรงเรียน';
      case 'ee_stories_funny':
        return en ? 'Funny Story' : 'เรื่องตลก';
      case 'ee_stories_bad_day':
        return en ? 'Bad Day' : 'วันที่แย่';
      case 'ee_stories_first_time':
        return en ? 'First Time' : 'ครั้งแรก';
      case 'ee_stories_favorite':
        return en ? 'Favorite Memory' : 'ความทรงจำโปรด';
      case 'ee_stories_last_night':
        return en ? 'Last Night' : 'เมื่อคืน';
      case 'ee_stories_review':
        return en ? 'Lesson Summary' : 'สรุปบทเรียน';
      case 'pron_th_1':
        return en ? 'TH Sound (think)' : 'เสียง TH (think)';
      case 'pron_th_2':
        return en ? 'TH Sound (this)' : 'เสียง TH (this)';
      case 'pron_w_1':
        return en ? 'W Sound' : 'เสียง W';
      case 'pron_v_1':
        return en ? 'V Sound' : 'เสียง V';
      case 'pron_rl_1':
        return en ? 'R vs L' : 'เสียง R กับ L';
      case 'pron_end_t_1':
        return en ? 'Ending T' : 'เสียง T ท้ายคำ';
      case 'pron_end_d_1':
        return en ? 'Ending D' : 'เสียง D ท้ายคำ';
      case 'pron_review_1':
        return en ? 'Review Challenge' : 'ทบทวนรวมเสียง';
      case 'pron_no_add_1':
        return en ? "Don't Add Sounds" : 'อย่าเติมเสียง';
      case 'pron_end_l_1':
        return en ? 'Ending L Sounds' : 'เสียง L ท้ายคำ';
      case 'pron_no_drop_1':
        return en ? "Don't Drop Sounds" : 'อย่าตัดเสียงท้าย';
      case 'pron_final_s_1':
        return en ? 'Final S Sounds' : 'เสียง S ท้ายคำ';
      case 'pron_tricky_1':
        return en ? 'Tricky Words' : 'คำที่อ่านไม่ง่าย';
      case 'pron_silent_1':
        return en ? 'Silent Letters' : 'ตัวอักษรเงียบ';
      case 'pron_ed_1':
        return en ? 'ED Endings' : 'เสียง ED ท้ายคำ';
      case 'pron_review_2':
        return en ? 'Review Challenge' : 'ทบทวนนิสัยการพูด';
      case 'pron_stress_1':
        return en ? 'Word Stress I' : 'เน้นเสียงคำ 2 พยางค์';
      case 'pron_stress_2':
        return en ? 'Word Stress II' : 'เน้นพยางค์หลัง';
      case 'pron_sent_stress_1':
        return en ? 'Sentence Stress' : 'เน้นคำสำคัญในประโยค';
      case 'pron_weak_1':
        return en ? 'Weak Words' : 'คำเล็ก ๆ พูดเบาลง';
      case 'pron_rhythm_1':
        return en ? 'Rhythm' : 'จังหวะของประโยค';
      case 'pron_review_3':
        return en ? 'Review Challenge' : 'ทบทวนจังหวะและการเน้น';
      case 'pron_link_1':
        return en ? 'Linking Sounds I' : 'เชื่อมเสียงพยัญชนะ + สระ';
      case 'pron_link_2':
        return en ? 'Linking Sounds II' : 'เชื่อมเสียงสระ + สระ';
      case 'pron_reduce_1':
        return en ? 'Reductions' : 'คำที่เจ้าของภาษาพูดสั้นลง';
      case 'pron_natural_1':
        return en ? 'Natural Phrases' : 'ประโยคที่พูดลื่น';
      case 'pron_flow_1':
        return en ? 'Everyday Flow' : 'ฝึกประโยคจริง';
      case 'pron_review_4':
        return en ? 'Review Challenge' : 'ทบทวนการพูดลื่น';
      case 'pron_short_i_1':
        return en ? 'Short vs Long I' : 'เสียง I สั้น vs ยาว';
      case 'pron_short_u_1':
        return en ? 'Short vs Long U' : 'เสียง U สั้น vs ยาว';
      case 'pron_e_a_1':
        return en ? 'E vs A' : 'เสียง E กับ A';
      case 'pron_o_1':
        return en ? 'O Sounds' : 'เสียง O';
      case 'pron_diph_1':
        return en ? 'Diphthongs' : 'สระคู่';
      case 'pron_review_5':
        return en ? 'Mixed Sound Challenge' : 'ท้าทายเสียงผสม';
      case 'fnd_v2_say_it_again':
        return en ? 'Say It Again' : 'พูดอีกครั้ง';
      case 'fnd_v2_how_do_you_feel':
        return en ? 'How Do You Feel?' : 'คุณรู้สึกอย่างไร?';
      case 'fnd_v2_we_they':
        return en ? 'We / They' : 'เรา / พวกเขา';
      case 'fnd_v2_numbers_11_20':
        return en ? 'Numbers 11–20' : 'ตัวเลข 11–20';
      case 'fnd_v2_basic_colors':
        return en ? 'Basic Colors' : 'สีพื้นฐาน';
      case 'fnd_v2_shop_things':
        return en ? 'Things at the Shop' : 'ของในร้าน';
      case 'fnd_v2_buying_something':
        return en ? 'Buying Something' : 'ซื้อของ';
      case 'fnd_v2_daily_actions':
        return en ? 'Daily Actions' : 'กิจวัตรประจำวัน';
      case 'fnd_v2_places_directions':
        return en ? 'Places & Simple Directions' : 'สถานที่และการบอกทาง';
      case 'fnd_v2_goodbye_closing':
        return en ? 'Goodbye & Closing' : 'กล่าวลาและจบสนทนา';
      default:
        return id;
    }
  }

  static String learnLessonsCompleted(
    int completed,
    int total,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? '$completed / $total Lessons Completed'
          : 'เรียนจบแล้ว $completed / $total บท';

  static String navSettings(ContentLocale locale) =>
      isEnglish(locale) ? 'Settings' : 'ตั้งค่า';

  // --- Settings ---

  static String settingsTitle(ContentLocale locale) => navSettings(locale);

  static String settingsLearningSection(ContentLocale locale) =>
      isEnglish(locale) ? 'Learning' : 'การเรียนรู้';

  static String settingsGeneralSection(ContentLocale locale) =>
      isEnglish(locale) ? 'General' : 'ทั่วไป';

  static String settingsLanguage(ContentLocale locale) =>
      isEnglish(locale) ? 'Language' : 'ภาษา';

  static String settingsUiVersion(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson screens' : 'หน้าบทเรียน';

  static String settingsUiVersionV1(ContentLocale locale) =>
      isEnglish(locale) ? 'Current (v1)' : 'หน้าเดิม (v1)';

  static String settingsUiVersionV2(ContentLocale locale) =>
      isEnglish(locale) ? 'New (v2)' : 'หน้าใหม่ (v2)';

  static String uiV2LessonCode(String code, ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson $code' : 'Lesson $code';

  static String uiV2PracticeCode(String code, ContentLocale locale) =>
      code.isEmpty
          ? (isEnglish(locale) ? 'Practice' : 'Practice')
          : (isEnglish(locale) ? 'Practice $code' : 'Practice $code');

  static String uiV2ReviewAgain(ContentLocale locale) =>
      isEnglish(locale) ? 'Review again' : 'ทบทวนอีกครั้ง';

  static String uiV2LessonDone(ContentLocale locale) =>
      isEnglish(locale) ? 'Completed' : 'เรียนจบแล้ว';

  static String uiV2MicTitle(ContentLocale locale) => isEnglish(locale)
      ? 'Turn on the mic to speak with Teacher B'
      : 'เปิดไมค์เพื่อฝึกพูดกับครูบี';

  static String uiV2MicBody(ContentLocale locale) => isEnglish(locale)
      ? 'Teacher B will hear you and help check your pronunciation'
      : 'ครูบีจะฟังเสียงคุณ และช่วยตรวจการออกเสียง';

  static String uiV2MicDenied(ContentLocale locale) => isEnglish(locale)
      ? 'The mic is off. You can turn it on in device Settings.'
      : 'ไมค์ถูกปิดอยู่ เปิดได้ที่การตั้งค่าของเครื่อง';

  static String uiV2MicAllow(ContentLocale locale) =>
      isEnglish(locale) ? 'Allow microphone' : 'อนุญาตไมค์';

  static String uiV2Continue(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ไปต่อ';

  static String uiV2SpeakSuccess(ContentLocale locale) =>
      isEnglish(locale) ? 'Speaking practice done!' : 'ฝึกพูดสำเร็จ!';

  static String uiV2YouTriedSpeaking(ContentLocale locale) =>
      isEnglish(locale) ? 'You tried speaking' : 'คุณลองพูด';

  static String uiV2Times(ContentLocale locale) =>
      isEnglish(locale) ? 'times' : 'ครั้ง';

  static String uiV2Accuracy(ContentLocale locale) =>
      isEnglish(locale) ? 'Accuracy' : 'ความแม่นยำ';

  static String uiV2TimeUsed(ContentLocale locale) =>
      isEnglish(locale) ? 'Time used' : 'นาทีที่ใช้';

  static String uiV2SpeakPractice(ContentLocale locale) =>
      isEnglish(locale) ? 'Speaking' : 'ฝึกพูด';

  static String uiV2VocabPractice(ContentLocale locale) =>
      isEnglish(locale) ? 'Vocabulary' : 'คำศัพท์';

  static String uiV2SayItGoal(ContentLocale locale) => isEnglish(locale)
      ? 'See the hint, then try saying it as a sentence'
      : 'เห็นคำใบ้ แล้วลองพูดเป็นประโยค';

  static String uiV2NewWordsGoal(ContentLocale locale) => isEnglish(locale)
      ? 'Meet new words, then try using them yourself'
      : 'รู้จักคำใหม่ แล้วลองใช้ด้วยตัวเอง';

  static String uiV2ListenPractice(ContentLocale locale) =>
      isEnglish(locale) ? 'Listening' : 'ฝึกฟัง';

  static String uiV2EmojiSpeakGoal(ContentLocale locale) => isEnglish(locale)
      ? 'Look at the emoji, then say the word'
      : 'ดูอิโมจิ แล้วพูดคำนั้น';

  static String uiV2SeeAndSayGoal(ContentLocale locale) => isEnglish(locale)
      ? 'Look at the picture, then say what you see'
      : 'ดูภาพ แล้วพูดสิ่งที่เห็น';

  static String uiV2ListenUpGoal(ContentLocale locale) => isEnglish(locale)
      ? 'Listen, then choose or say what you heard'
      : 'ฟัง แล้วเลือกหรือพูดสิ่งที่ได้ยิน';

  static String uiV2StoryBitesGoal(ContentLocale locale) => isEnglish(locale)
      ? 'Listen to the story, then answer the questions'
      : 'ฟังเรื่อง แล้วตอบคำถาม';

  static String uiV2Minutes(int minutes, ContentLocale locale) =>
      isEnglish(locale) ? '$minutes min' : '$minutes นาที';

  static String uiV2StartPlay(ContentLocale locale) =>
      isEnglish(locale) ? 'Start' : 'เริ่มเล่น';

  static String uiV2TryMission(String title, ContentLocale locale) =>
      isEnglish(locale) ? 'Try mission $title' : 'ลองภารกิจ$title';

  static String settingsLessonLanguage(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson Language' : 'ภาษาในการสอน';

  static String settingsLessonLanguageThai(ContentLocale locale) =>
      isEnglish(locale) ? 'Thai' : 'ไทย';

  static String settingsLessonLanguageEnglish(ContentLocale locale) =>
      'English';

  static String settingsTestMicrophone(ContentLocale locale) =>
      isEnglish(locale) ? 'Test Microphone' : 'ทดสอบไมโครโฟน';

  static String settingsVoiceSpeed(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson voice speed' : 'ความเร็วเสียงบทเรียน';

  static String settingsLessonBgm(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson music' : 'เพลงประกอบบทเรียน';

  static String settingsResetCourse(ContentLocale locale) =>
      isEnglish(locale) ? 'Reset course progress' : 'รีเซ็ตความคืบหน้าคอร์ส';

  static String settingsResetCoursePickTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Which course?' : 'รีเซ็ตคอร์สไหน?';

  static String settingsResetCourseFoundation(ContentLocale locale) =>
      isEnglish(locale) ? 'Foundation (A1)' : 'Foundation (A1)';

  static String settingsResetCourseAdventure(ContentLocale locale) =>
      isEnglish(locale) ? 'Adventure (A2)' : 'Adventure (A2)';

  static String settingsResetCourseTitle(
    ContentLocale locale, {
    required String courseLabel,
  }) =>
      isEnglish(locale) ? 'Reset $courseLabel?' : 'รีเซ็ต $courseLabel?';

  static String settingsResetCourseBody(
    ContentLocale locale, {
    required String courseLabel,
  }) =>
      isEnglish(locale)
          ? 'This clears your $courseLabel progress so you start from the beginning. Other courses, bananas, membership, streak, and avatars are kept.'
          : 'จะล้างความคืบหน้า $courseLabel แล้วเริ่มจากต้นใหม่ คอร์สอื่น กล้วย สมาชิก สตรีค และอวาตาร์ยังอยู่เหมือนเดิม';

  static String settingsResetCourseConfirm(ContentLocale locale) =>
      isEnglish(locale) ? 'Reset' : 'รีเซ็ต';

  static String settingsResetCourseDone(
    ContentLocale locale, {
    required String courseLabel,
  }) =>
      isEnglish(locale)
          ? '$courseLabel reset — you can start from the first stage'
          : 'รีเซ็ต $courseLabel แล้ว — เริ่มจากด่านแรกได้เลย';

  static String settingsResetCourseFailed(ContentLocale locale) =>
      isEnglish(locale) ? 'Couldn’t reset course. Try again.' : 'รีเซ็ตคอร์สไม่สำเร็จ ลองอีกครั้งนะ';

  static String settingsThaiSubtitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Thai Subtitle' : 'คำบรรยายไทย';

  static String settingsNotifications(ContentLocale locale) =>
      isEnglish(locale) ? 'Notifications' : 'การแจ้งเตือน';

  static String settingsReminderTime(ContentLocale locale) =>
      isEnglish(locale) ? 'Reminder time' : 'เวลาแจ้งเตือน';

  static String settingsReminderNotSet(ContentLocale locale) =>
      isEnglish(locale) ? 'Not set' : 'ยังไม่ตั้ง';

  static String settingsReminderMorning(ContentLocale locale) =>
      isEnglish(locale) ? 'Morning · 08:00' : 'ช่วงเช้า · 08:00';

  static String settingsReminderNoon(ContentLocale locale) =>
      isEnglish(locale) ? 'Noon · 12:00' : 'ช่วงเที่ยง · 12:00';

  static String settingsReminderEvening(ContentLocale locale) =>
      isEnglish(locale) ? 'Evening · 20:00' : 'ช่วงค่ำ · 20:00';

  static String settingsRateApp(ContentLocale locale) =>
      isEnglish(locale) ? 'Rate Banana English' : 'ให้คะแนน Banana English';

  static String lessonRatingFinished(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson complete' : 'เรียนจบบทเรียนแล้ว';

  static String lessonRatingAsk(ContentLocale locale) =>
      isEnglish(locale) ? 'How was this lesson?' : 'บทเรียนนี้เป็นอย่างไรบ้าง?';

  static String lessonRatingHint(ContentLocale locale) => isEnglish(locale)
      ? 'Your rating helps us personalize what comes next'
      : 'คะแนนของคุณช่วยให้เราปรับสิ่งต่อไปให้เหมาะกับคุณมากขึ้น';

  // ── Mini-game rating (first-play) ─────────────────────────────────

  static String gameRatingAsk(ContentLocale locale) =>
      isEnglish(locale) ? 'How was this game?' : 'เกมนี้เป็นอย่างไรบ้าง?';

  static String gameRatingHint(ContentLocale locale) => isEnglish(locale)
      ? 'Your feedback helps us make the game better'
      : 'ความคิดเห็นของคุณช่วยให้เราพัฒนาเกมให้ดียิ่งขึ้น';

  static String lessonRatingTapStars(ContentLocale locale) =>
      isEnglish(locale) ? 'Tap a star to rate' : 'แตะดาวเพื่อให้คะแนน';

  static String lessonRatingContinue(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ไปต่อ';

  static String lessonRatingFeedbackAsk(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Anything we can improve? (optional)'
          : 'มีอะไรที่อยากให้ปรับไหม? (ไม่บังคับ)';

  static String lessonRatingFeedbackHint(ContentLocale locale) =>
      isEnglish(locale)
          ? 'e.g. too long, too hard, AI talked too much'
          : 'เช่น บทเรียนยาวไป / ยากไป / AI พูดเยอะ';

  static String lessonRatingSkip(ContentLocale locale) =>
      isEnglish(locale) ? 'Skip' : 'ข้าม';

  static String lessonRatingDontAskAgain(ContentLocale locale) =>
      isEnglish(locale) ? "Don't ask again" : 'ไม่ต้องถามอีก';

  static String lessonRatingCommentBonus(int bananas, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Thanks! +$bananas banana${bananas == 1 ? '' : 's'}'
          : 'ขอบคุณ! ได้กล้วย +$bananas ลูก';

  static String rateAppPromptStreakBadge(int days, ContentLocale locale) =>
      isEnglish(locale) ? '🔥 $days-day streak!' : '🔥 $days วันติดต่อกันแล้ว!';

  static String rateAppPromptPraise(ContentLocale locale) => isEnglish(locale)
      ? 'Teacher Bee is so happy you keep practicing 💛'
      : 'ครูพี่บีดีใจมากที่คุณฝึกต่อเนื่อง 💛';

  static String rateAppPromptAsk(ContentLocale locale) => isEnglish(locale)
      ? 'Enjoying Banana English?\nA 5-star rating would mean a lot to the team ⭐'
      : 'ชอบ Banana English ไหมครับ?\nฝากให้ 5 ดาว เป็นกำลังใจให้ทีมงานด้วยนะครับ ⭐';

  static String rateAppPromptPrimaryCta(ContentLocale locale) =>
      isEnglish(locale) ? '★ Rate 5 stars' : '★ ให้ 5 ดาว';

  static String rateAppPromptSecondaryCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Maybe later' : 'ไว้ทีหลัง';

  static String rateAppPromptFeedbackCta(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Suggestions / Report a problem'
          : 'มีข้อเสนอแนะ / แจ้งปัญหา';

  static String settingsChatDeveloper(ContentLocale locale) =>
      isEnglish(locale) ? 'Chat with developer' : 'คุยกับผู้พัฒนา';

  static String settingsBugReport(ContentLocale locale) =>
      isEnglish(locale) ? 'Report a bug' : 'แจ้งบัก';

  static String settingsBugReportTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Report a bug' : 'แจ้งบัก';

  static String settingsBugReportSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Tell us what went wrong. A screenshot helps a lot.'
          : 'เล่าอาการที่เจอได้เลย ถ้ามีแคปจอจะช่วยมาก';

  static String settingsBugReportHint(ContentLocale locale) => isEnglish(locale)
      ? 'What happened? Which screen?'
      : 'เกิดอะไรขึ้น อยู่หน้าไหน';

  static String settingsBugReportAddScreenshot(ContentLocale locale) =>
      isEnglish(locale) ? 'Add screenshot' : 'แนบแคปจอ';

  static String settingsBugReportChangeScreenshot(ContentLocale locale) =>
      isEnglish(locale) ? 'Change screenshot' : 'เปลี่ยนแคปจอ';

  static String settingsBugReportRemoveScreenshot(ContentLocale locale) =>
      isEnglish(locale) ? 'Remove' : 'ลบรูป';

  static String settingsBugReportSubmit(ContentLocale locale) =>
      isEnglish(locale) ? 'Send report' : 'ส่งรายงาน';

  static String settingsBugReportSent(
    ContentLocale locale,
    String ticketCode,
  ) =>
      isEnglish(locale)
          ? 'Ticket $ticketCode is open. We’ll take a look.'
          : 'เปิด ticket $ticketCode แล้วครับ เดี๋ยวทีมดูให้นะครับ';

  static String settingsBugReportMessageShort(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Please write a bit more about the problem.'
          : 'ช่วยเล่าอาการอีกนิดนะครับ';

  static String settingsBugReportPickFailed(ContentLocale locale) =>
      isEnglish(locale) ? 'Could not open your photos.' : 'เปิดคลังรูปไม่ได้';

  static String settingsBugReportSendFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not send the report. Try again.'
          : 'ส่งรายงานไม่สำเร็จ ลองอีกครั้งนะครับ';

  static String settingsBugReportNeedsAuth(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not attach the screenshot. Try again in a moment.'
          : 'แนบแคปจอไม่ได้ ลองอีกครั้งนะครับ';

  static String settingsBugReportEmptyFile(ContentLocale locale) =>
      isEnglish(locale)
          ? 'That screenshot file is empty.'
          : 'ไฟล์แคปจอว่างเปล่า';

  static String settingsBugReportTooLarge(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Screenshot is too large (max 8 MB).'
          : 'แคปจอใหญ่เกินไป (ไม่เกิน 8 MB)';

  static String settingsBugReportBadType(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Use a JPG, PNG, or WebP screenshot.'
          : 'ใช้รูป JPG, PNG หรือ WebP นะครับ';

  static String settingsPrivacyPolicy(ContentLocale locale) =>
      isEnglish(locale) ? 'Privacy Policy' : 'นโยบายความเป็นส่วนตัว';

  static String settingsTermsOfService(ContentLocale locale) =>
      isEnglish(locale) ? 'Terms of Service' : 'ข้อกำหนดการใช้งาน';

  static String settingsAppVersion(ContentLocale locale) =>
      isEnglish(locale) ? 'App Version' : 'เวอร์ชันแอป';

  static String settingsGuestAccount(ContentLocale locale) =>
      isEnglish(locale) ? 'Guest Account' : 'บัญชีผู้เยี่ยมชม';

  static String settingsAccountSection(ContentLocale locale) =>
      isEnglish(locale) ? 'Account' : 'บัญชี';

  static String settingsCommunityTitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Join Banana English Community'
          : 'เข้าร่วม Banana English Community';

  static String settingsCommunitySubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Chat, share feedback, and follow updates via LINE Open Chat'
          : 'พูดคุย แชร์ Feedback และติดตามข่าวสารผ่าน LINE Open Chat';

  static String settingsCommunityCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Join Community →' : 'เข้าร่วม Community →';

  static String settingsCommunityOpenFailed(
    Object error,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Could not open Community link: $error'
          : 'เปิดลิงก์ Community ไม่สำเร็จ: $error';

  static String settingsAccountGuest(ContentLocale locale) =>
      isEnglish(locale) ? 'Guest' : 'ผู้เยี่ยมชม';

  static String settingsAccountTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Account' : 'บัญชี';

  static String settingsAccountWelcome(ContentLocale locale) =>
      isEnglish(locale) ? 'Welcome!' : 'Welcome!';

  static String settingsAccountWelcomeSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Sign in to save your progress and sync your data.'
          : 'เข้าสู่ระบบเพื่อบันทึกความคืบหน้าและซิงก์ข้อมูลของคุณ';

  static String settingsContinueAsGuest(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue as Guest' : 'Continue as Guest';

  static String settingsContinueWithApple(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue with Apple' : 'Continue with Apple';

  static String settingsContinueWithGoogle(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue with Google' : 'Continue with Google';

  static String settingsAuthSecureFooter(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Secure — we do not share your personal data'
          : 'ปลอดภัย ไม่เปิดเผยข้อมูลส่วนตัว';

  static String settingsSignInWith(ContentLocale locale) =>
      isEnglish(locale) ? 'Sign in with' : 'Sign in with';

  static String settingsSignedInWith(ContentLocale locale) =>
      isEnglish(locale) ? 'Signed in with' : 'เข้าสู่ระบบด้วย';

  static String settingsLinkOtherAccounts(ContentLocale locale) =>
      isEnglish(locale) ? 'Link other accounts' : 'เชื่อมต่อบัญชีอื่น';

  static String settingsLinkApple(ContentLocale locale) =>
      isEnglish(locale) ? 'Link Apple' : 'เชื่อมต่อ Apple';

  static String settingsLinkGoogle(ContentLocale locale) =>
      isEnglish(locale) ? 'Link Google' : 'เชื่อมต่อ Google';

  static String settingsSignOut(ContentLocale locale) =>
      isEnglish(locale) ? 'Sign out' : 'Sign out';

  static String settingsDeleteAccount(ContentLocale locale) =>
      isEnglish(locale) ? 'Delete Account' : 'ลบบัญชี';

  static String settingsDeleteAccountTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Delete account?' : 'ลบบัญชี?';

  static String settingsDeleteAccountBody(ContentLocale locale) => isEnglish(
          locale)
      ? 'This permanently deletes your progress and account data. This cannot be undone.'
      : 'การกระทำนี้จะลบความคืบหน้าและข้อมูลบัญชีถาวร ไม่สามารถกู้คืนได้';

  static String settingsDeleteAccountConfirm(ContentLocale locale) =>
      isEnglish(locale) ? 'Delete permanently' : 'ลบถาวร';

  static String settingsDeleteAccountFailed(
    Object error,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Could not delete account: $error'
          : 'ลบบัญชีไม่สำเร็จ: $error';

  static String settingsAuthSuccess(ContentLocale locale) =>
      isEnglish(locale) ? 'Signed in successfully!' : 'เข้าสู่ระบบสำเร็จ!';

  static String settingsBackToShop(ContentLocale locale) =>
      isEnglish(locale) ? 'Back to Shop' : 'กลับไปที่ Shop';

  static String settingsShopLoginRequired(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Sign in to buy Banana Tickets'
          : 'เข้าสู่ระบบเพื่อซื้อ Banana Tickets';

  static String bananaTicketsTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Banana Tickets' : 'Banana Tickets';

  static String bananaWalletTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Your bananas' : 'กล้วยของคุณ';

  static String bananaWalletTotalLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Total bananas you can use' : 'กล้วยที่ใช้ได้ทั้งหมด';

  static String bananaWalletFreeTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Free bananas' : 'กล้วยฟรี';

  static String bananaWalletUseFirst(ContentLocale locale) =>
      isEnglish(locale) ? 'Use first' : 'ใช้ก่อน';

  static String bananaWalletFreeRefill(
    int max,
    int hours,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? '+1 every $hours hours · up to $max free'
          : 'เติม 1 ลูกทุก $hours ชม. สะสมฟรีได้สูงสุด $max ลูก';

  static String bananaWalletNextRefill(Duration left, ContentLocale locale) {
    final h = left.inHours;
    final m = left.inMinutes.remainder(60);
    if (isEnglish(locale)) {
      return h > 0 ? 'Next banana in ${h}h ${m}m' : 'Next banana in ${m}m';
    }
    return h > 0 ? 'ลูกถัดไปในอีก $h ชม. $m นาที' : 'ลูกถัดไปในอีก $m นาที';
  }

  static String bananaWalletSavedTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Saved bananas' : 'กล้วยสะสม';

  static String bananaWalletSavedFrom(ContentLocale locale) => isEnglish(locale)
      ? 'From purchases and bonus rewards'
      : 'จากการซื้อและรางวัลโบนัส';

  static String bananaWalletSavedKeep(ContentLocale locale) => isEnglish(locale)
      ? 'Keep them — they don’t expire'
      : 'เก็บไว้ใช้ได้ ไม่หมดอายุ';

  static String bananaTicketsSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Use for extra Missions and Games'
      : 'ใช้สำหรับเล่น Mission และ Games เพิ่ม';

  static String bananaTicketsYouHave(int balance, ContentLocale locale) =>
      isEnglish(locale) ? 'You have $balance' : 'คุณมี $balance';

  static String bananaTicketsYouHaveLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'You have' : 'คุณมี';

  static String bananaShopTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Top up Banana Tickets' : 'เติม Banana Tickets';

  static String bananaShopSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Keep practicing now — no need to wait until tomorrow'
      : 'ฝึกพูดต่อได้ทันที ไม่ต้องรอวันพรุ่งนี้';

  static String bananaShopBalanceChip(int balance, ContentLocale locale) =>
      isEnglish(locale)
          ? 'You have $balance Tickets'
          : 'ตอนนี้คุณมี $balance Tickets';

  static String bananaShopBuy(ContentLocale locale) =>
      isEnglish(locale) ? 'Buy' : 'ซื้อ';

  static String bananaShopFillPack(int count, ContentLocale locale) =>
      isEnglish(locale) ? 'Get $count Tickets' : 'เติม $count Tickets';

  static String bananaShopFillPackWithPrice(
    int count,
    String priceLabel,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Get $count Tickets — $priceLabel'
          : 'เติม $count Tickets — $priceLabel';

  static String bananaShopBestValue(ContentLocale locale) =>
      isEnglish(locale) ? 'Best Value' : 'คุ้มที่สุด';

  static String bananaShopPackLabel(int count, ContentLocale locale) =>
      isEnglish(locale) ? '$count Tickets' : '$count Tickets';

  static String bananaShopPackLessons(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Practice $count more lessons'
          : 'ฝึกได้อีก $count บท';

  static String bananaShopUnitPrice(
    String pricePerTicket, {
    required bool highlight,
    required ContentLocale locale,
  }) {
    if (isEnglish(locale)) {
      return highlight
          ? 'Only $pricePerTicket / Ticket'
          : '$pricePerTicket / Ticket';
    }
    return highlight
        ? 'เพียง $pricePerTicket / Ticket'
        : '$pricePerTicket / Ticket';
  }

  static String bananaShopNeverExpires(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Purchased tickets never expire'
          : 'Tickets ที่ซื้อไม่มีวันหมดอายุ';

  static String bananaShopPurchaseSuccess(
    int count,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? '+$count Banana Tickets added!'
          : 'ได้รับ Banana Tickets +$count แล้ว!';

  static String bananaShopPurchaseFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Purchase could not be completed'
          : 'ซื้อไม่สำเร็จ ลองใหม่อีกครั้ง';

  static String bananaShopVerifyFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? 'We could not verify this purchase. Bananas were not added.'
          : 'ยืนยันการซื้อไม่สำเร็จ ยังไม่ได้เพิ่มกล้วย';

  static String bananaShopRestoreCta(ContentLocale locale) => isEnglish(locale)
      ? 'Paid but no bananas? Tap to claim'
      : 'ซื้อแล้วแต่กล้วยไม่เข้า? แตะเพื่อรับกล้วย';

  static String bananaShopRestoreNone(ContentLocale locale) => isEnglish(locale)
      ? 'No store purchase found on this Google account'
      : 'ไม่พบรายการซื้อบนบัญชี Google นี้';

  static String bananaShopSignInToBuy(ContentLocale locale) => isEnglish(locale)
      ? 'Sign in with Google or Apple before buying'
      : 'ล็อกอิน Google หรือ Apple ก่อนซื้อ';

  static String bananaShopNotConfigured(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Shop is not available yet on this build'
          : 'ยังเปิดร้านค้าไม่ได้ในเวอร์ชันนี้';

  static String bananaShopDone(ContentLocale locale) =>
      isEnglish(locale) ? 'Done' : 'เสร็จแล้ว';

  static String bananaShopBuyMore(ContentLocale locale) =>
      isEnglish(locale) ? 'Buy the team a coffee' : 'เลี้ยงกาแฟทีมพัฒนา';

  static String bananaShopSupportBlurb(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'A little thank-you for supporting Banana English 💛'
          : 'รับ $count กล้วย ไปเล่นต่อได้เลย และช่วยให้เราสร้างคอนเทนต์ดี ๆ ต่อไป';

  static String bananaShopCoffeeCta(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Buy a coffee + $count bananas'
          : 'เลี้ยงกาแฟ + รับ $count กล้วย';

  static String bananaShopBenefitLessons(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Help us make new lessons'
          : 'ช่วยให้เราพัฒนาบทเรียนใหม่ ๆ';

  static String bananaShopBenefitLongTerm(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Make the app better over time'
          : 'ทำใหแอปดีขึ้นต่อไปในระยะยาว';

  static String bananaShopBenefitThanks(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Thanks for being part of Banana English'
          : 'ขอบคุณที่เป็นส่วนหนึ่งของ Banana English นะครับ';

  static String bananaShopDailyFreeNote(
    int max,
    int hours,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Free: +1 Ticket every $hours hours (up to $max)'
          : 'รับฟรี 1 Ticket ทุก $hours ชม. (สะสมสูงสุด $max)';

  static String settingsAuthFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Sign-in failed: $error'
          : 'เข้าสู่ระบบไม่สำเร็จ: $error';

  static String settingsAuthFailedGeneric(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Couldn’t sign in. Please try again.'
          : 'เข้าสู่ระบบไม่สำเร็จ ลองอีกครั้งนะ';

  static String settingsAuthSessionReplacedTitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Signed in on another device'
          : 'เข้าสู่ระบบที่เครื่องอื่นแล้ว';

  static String settingsAuthSessionReplacedBody(ContentLocale locale) => isEnglish(
          locale)
      ? 'This account is now signed in on another phone, so this device was signed out. Sign in again here if you want to keep using this one.'
      : 'บัญชีนี้ถูกใช้บนมือถือเครื่องอื่น เครื่องนี้เลยออกจากระบบให้นะ อยากใช้เครื่องนี้ต่อก็เข้าสู่ระบบได้อีกครั้ง';

  static String settingsAuthSessionReplacedSnackbar(ContentLocale locale) => isEnglish(
          locale)
      ? 'Signed in on another device. Sign in again here to keep using this phone.'
      : 'บัญชีนี้เข้าสู่ระบบที่เครื่องอื่นแล้ว — เข้าสู่ระบบที่เครื่องนี้ได้อีกครั้ง';

  static String settingsAuthSessionReplacedCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Got it' : 'เข้าใจแล้ว';

  static String settingsAuthLoadFailedTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Couldn’t load your account' : 'โหลดบัญชีไม่สำเร็จ';

  static String settingsAuthLoadFailedBody(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Check your connection and try again.'
          : 'เช็กเน็ตแล้วลองอีกครั้งนะ';

  static String settingsAuthRetry(ContentLocale locale) =>
      isEnglish(locale) ? 'Try again' : 'ลองอีกครั้ง';

  static String settingsProviderGoogle(ContentLocale locale) => 'Google';

  static String settingsProviderApple(ContentLocale locale) => 'Apple';

  /// Profile button: says what tapping does.
  static String settingsChangeAvatar(ContentLocale locale) =>
      isEnglish(locale) ? 'Change character' : 'เปลี่ยนตัวละคร';

  /// Picker title (keeps the "collection" feel, shown with an owned count).
  static String settingsChooseAvatar(ContentLocale locale) =>
      isEnglish(locale) ? 'My characters' : 'ตัวละครของฉัน';

  static String settingsComingSoon(ContentLocale locale) =>
      isEnglish(locale) ? 'Coming soon' : 'เร็วๆ นี้';

  static String settingsOn(ContentLocale locale) =>
      isEnglish(locale) ? 'On' : 'เปิด';

  static String settingsOff(ContentLocale locale) =>
      isEnglish(locale) ? 'Off' : 'ปิด';

  static String settingsVoiceSpeedSlow(ContentLocale locale) =>
      isEnglish(locale) ? 'Slow' : 'ช้า';

  static String settingsVoiceSpeedNormal(ContentLocale locale) =>
      isEnglish(locale) ? 'Normal' : 'ปกติ';

  static String uiV2RewardsHeading(ContentLocale locale, int count) {
    if (count <= 1) {
      return isEnglish(locale) ? 'Special reward!' : 'ได้รับรางวัลพิเศษ!';
    }
    return isEnglish(locale)
        ? '$count special rewards!'
        : 'ได้รับรางวัลพิเศษ $count อย่าง!';
  }

  static String uiV2RewardsWaiting(ContentLocale locale) =>
      isEnglish(locale) ? 'A reward is waiting!' : 'มีรางวัลรอคุณอยู่!';

  static String uiV2RewardsTapToOpen(ContentLocale locale) =>
      isEnglish(locale) ? 'Tap to open' : 'แตะเพื่อเปิด';

  static String uiV2RewardsCollect(ContentLocale locale) =>
      isEnglish(locale) ? 'Collect' : 'เก็บรางวัล';

  static String uiV2RewardNewBadge(ContentLocale locale) =>
      isEnglish(locale) ? 'New badge' : 'เหรียญตราใหม่';

  static String uiV2RewardBadgeWhere(ContentLocale locale) =>
      isEnglish(locale) ? 'See it in Journey' : 'ดูได้ในหน้า Journey';

  static String uiV2ReviewRewardAlreadyToday(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Review reward already collected today'
          : 'วันนี้รับรางวัลรอบทบทวนไปแล้วครับ';

  static String settingsVoiceSpeedQuick(ContentLocale locale) =>
      isEnglish(locale) ? 'A bit faster' : 'เร็วขึ้นนิด';

  static String settingsVoiceSpeedFast(ContentLocale locale) =>
      isEnglish(locale) ? 'Fast' : 'เร็ว';

  static String settingsLanguageThai(ContentLocale locale) =>
      isEnglish(locale) ? 'Thai' : 'ไทย';

  static String settingsLanguageEnglish(ContentLocale locale) => 'English';

  static String settingsEditNameTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Edit name' : 'แก้ไขชื่อ';

  static String settingsEditNameHint(ContentLocale locale) =>
      isEnglish(locale) ? 'Your name' : 'ชื่อของคุณ';

  static String settingsCancel(ContentLocale locale) =>
      isEnglish(locale) ? 'Cancel' : 'ยกเลิก';

  static String settingsOk(ContentLocale locale) =>
      isEnglish(locale) ? 'OK' : 'ตกลง';

  static String settingsSave(ContentLocale locale) =>
      isEnglish(locale) ? 'Save' : 'บันทึก';

  static String settingsNameRequired(ContentLocale locale) =>
      isEnglish(locale) ? 'Please enter a name' : 'กรุณาใส่ชื่อ';

  static String settingsNameChanged(String name, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Name changed to "$name"'
          : 'เปลี่ยนชื่อเป็น "$name" แล้ว';

  static String settingsNameSaveFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not save name: $error'
          : 'บันทึกชื่อไม่สำเร็จ: $error';

  static String settingsMicReady(ContentLocale locale) =>
      isEnglish(locale) ? 'Microphone is ready ✓' : 'ไมโครโฟนพร้อมใช้งานแล้ว ✓';

  static String settingsMicDenied(ContentLocale locale) => isEnglish(locale)
      ? 'Microphone permission denied — enable it in device settings'
      : 'ยังไม่ได้สิทธิ์ไมโครโฟน — เปิดในการตั้งค่าเครื่อง';

  static String settingsMicTestFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Microphone test failed: $error'
          : 'ทดสอบไมโครโฟนไม่สำเร็จ: $error';

  static String micPermissionTitle(ContentLocale locale) => isEnglish(locale)
      ? 'Enable your microphone to practice speaking'
      : 'เปิดไมโครโฟนเพื่อฝึกพูด';

  static String micPermissionBody(ContentLocale locale) => isEnglish(locale)
      ? 'Banana English needs your microphone to hear you\nand check your English pronunciation.'
      : 'Banana English ต้องใช้ไมโครโฟนเพื่อฟังเสียงของคุณ\nแล้ววิเคราะห์การออกเสียงภาษาอังกฤษ';

  static String micPermissionContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ไปต่อเลย';

  static String micPermissionTryAgainCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Try again' : 'ลองอีกครั้ง';

  static String micPermissionBlocked(ContentLocale locale) => isEnglish(locale)
      ? 'Microphone access is blocked. Please turn it on in your device Settings.'
      : 'ไมโครโฟนถูกปิดกั้น กรุณาเปิดใน Settings ของเครื่อง';

  static String micPermissionOpenSettingsCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Open Settings' : 'ไปตั้งค่า';

  static String micPermissionBackCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Back' : 'ย้อนกลับ';

  // —— Onboarding (welcome → level survey → intro/result → notifications → about you → acquisition) ——

  static String landingHeadlineLine1(ContentLocale locale) =>
      isEnglish(locale) ? 'Your English' : 'การผจญภัย';

  static String landingHeadlineLine2(ContentLocale locale) =>
      isEnglish(locale) ? 'adventure' : 'ภาษาอังกฤษของคุณ';

  static String landingHeadlineLine3(ContentLocale locale) =>
      isEnglish(locale) ? 'starts here' : 'เริ่มต้นที่นี่';

  static String landingSubtitlePrefix(ContentLocale locale) => isEnglish(locale)
      ? 'Stop memorizing — time to speak for real!\nwith '
      : 'เลิกท่องจำ ถึงเวลาลองพูดจริง!\nกับ ';

  static String landingStartCta(ContentLocale locale) =>
      isEnglish(locale) ? "Let's go!" : 'เริ่มเลย!';

  static String landingAlreadyHaveAccount(ContentLocale locale) =>
      isEnglish(locale) ? 'Already have an account?' : 'มีบัญชีอยู่แล้ว?';

  static String landingSignInCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Sign in' : 'เข้าสู่ระบบ';

  static String landingSignInTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Sign in' : 'เข้าสู่ระบบ';

  static String landingSignInSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'Load your progress from another device.'
      : 'โหลดความคืบหน้าจากอุปกรณ์อื่น';

  static String landingSignInMobileOnly(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Sign-in is available on the iOS and Android app only.'
          : 'เข้าสู่ระบบใช้ได้บนแอป iOS และ Android เท่านั้น';

  static String purchaseSignInTitle(ContentLocale locale) => isEnglish(locale)
      ? 'Save this purchase'
      : 'เก็บสิทธิ์ไว้กับบัญชี';

  static String purchaseSignInSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Sign in once. If you delete the app and install it again, this purchase is still here.'
          : 'ล็อกอินครั้งนี้ แล้วลบแอปลงใหม่ สิทธิ์ยังอยู่';

  static String purchaseSignInSkip(ContentLocale locale) => isEnglish(locale)
      ? 'Skip and buy'
      : 'ข้าม ซื้อต่อเลย';

  static String aiPolicyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'AI & Your Privacy' : 'AI และความเป็นส่วนตัว';

  static String aiPolicyIntro(ContentLocale locale) => isEnglish(locale)
      ? 'Banana English uses AI to help you practice speaking English.'
      : 'Banana English ใช้ AI เพื่อช่วยคุณฝึกพูดภาษาอังกฤษ';

  static String aiPolicyVoiceTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Your voice' : 'เสียงของคุณ';

  static String aiPolicyVoiceBody(ContentLocale locale) => isEnglish(locale)
      ? 'May be sent to Groq to turn your speech into text.'
      : 'อาจถูกส่งไปยัง Groq เพื่อแปลงเสียงพูดเป็นข้อความ';

  static String aiPolicyAnswersTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Your answers' : 'คำตอบของคุณ';

  static String aiPolicyAnswersBody(ContentLocale locale) => isEnglish(locale)
      ? 'May be sent to Google Gemini to understand your answers and provide feedback.'
      : 'อาจถูกส่งไปยัง Google Gemini เพื่อเข้าใจคำตอบและให้คำแนะนำ';

  static String aiPolicyContextTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Lesson context' : 'บริบทบทเรียน';

  static String aiPolicyContextBody(ContentLocale locale) => isEnglish(locale)
      ? 'May be sent to Google Gemini to understand the conversation.'
      : 'อาจถูกส่งไปยัง Google Gemini เพื่อเข้าใจบทสนทนา';

  static String aiPolicyNotice(ContentLocale locale) => isEnglish(locale)
      ? 'We only use this information to provide your English learning experience.'
      : 'เราใช้ข้อมูลนี้เพื่อมอบประสบการณ์เรียนภาษาอังกฤษให้คุณเท่านั้น';

  static String aiPolicyAgreeCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Agree & Continue' : 'ยอมรับและไปต่อ';

  static String aiPolicyCloseTooltip(ContentLocale locale) =>
      isEnglish(locale) ? 'Close' : 'ปิด';

  static String aiPolicyOpenFailed(ContentLocale locale) => isEnglish(locale)
      ? 'Could not open Privacy Policy. Please try again.'
      : 'เปิดนโยบายความเป็นส่วนตัวไม่สำเร็จ ลองอีกครั้งนะ';

  static String introResultGreeting(String userName, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Great job, $userName!'
          : 'เก่งมากครับ คุณ $userName!';

  static String introResultSubtitle(ContentLocale locale) => isEnglish(locale)
      ? "Here's your starting English level"
      : 'นี่คือระดับภาษาเริ่มต้นของคุณ';

  static String introResultPronunciationLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Pronunciation' : 'การออกเสียง';

  static String introResultConfidenceLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Confidence' : 'ความมั่นใจ';

  static String introResultListeningLabel(ContentLocale locale) =>
      isEnglish(locale) ? 'Listening' : 'การฟัง';

  static String introResultContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ไปต่อ';

  static String introResultLoadFailed(ContentLocale locale) =>
      isEnglish(locale) ? "Couldn't load your results" : 'โหลดผลลัพธ์ไม่สำเร็จ';

  static String introResultRetryCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Try again' : 'ลองใหม่';

  static String notificationIntroTitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'New missions are ready! 🍌'
          : 'ภารกิจใหม่พร้อมแล้ว! 🍌';

  /// Onboarding v3 notify step — same copy as v1, without the banana emoji.
  static String notificationIntroTitleV3(ContentLocale locale) =>
      isEnglish(locale)
          ? 'New missions are ready!'
          : 'ภารกิจใหม่พร้อมแล้ว!';

  static String notificationIntroBody(ContentLocale locale) => isEnglish(locale)
      ? 'Let Teacher Bee remind you when a new daily mission is ready'
      : 'ให้ครูพี่บีแจ้งเตือนเมื่อมีภารกิจใหม่ทุกวัน';

  static String notificationIntroAllowCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Sounds good!' : 'ได้เลย!';

  static String notificationIntroEnabling(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Turning on notifications...'
          : 'กำลังเปิดการแจ้งเตือน...';

  static String notificationIntroLaterCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Maybe later' : 'ไว้ทีหลัง';

  static String notificationIntroBlocked(ContentLocale locale) => isEnglish(
          locale)
      ? 'Notifications are turned off. Please enable them in your device Settings.'
      : 'การแจ้งเตือนถูกปิดอยู่ กรุณาเปิดใน Settings ของเครื่อง';

  static String notificationIntroFailed(ContentLocale locale) => isEnglish(
          locale)
      ? 'Couldn\'t enable notifications. Try again, or tap "Maybe later" to continue.'
      : 'ยังเปิดการแจ้งเตือนไม่สำเร็จ ลองอีกครั้ง หรือกด “ไว้ทีหลัง” เพื่อไปต่อได้เลย';

  static String englishLevelSurveyTitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Where do you think\nyour English is at?'
          : 'คุณคิดว่าภาษาอังกฤษ\nของคุณอยู่ระดับไหน?';

  static String englishLevelSurveyContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ไปต่อ';

  static String englishLevelSurveySaving(ContentLocale locale) =>
      isEnglish(locale) ? 'Saving...' : 'กำลังบันทึก...';

  static String englishLevelSurveySaveFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? "Couldn't save. Please try again."
          : 'บันทึกไม่สำเร็จ ลองอีกครั้งนะ';

  static String ov2NameTitle(ContentLocale locale) => isEnglish(locale)
      ? 'What should we\ncall you?'
      : 'ให้เราเรียกคุณว่าอะไร?';

  static String ov2NameSubtitle(ContentLocale locale) => isEnglish(locale)
      ? 'This name shows up in your lessons'
      : 'ชื่อนี้จะปรากฏในบทเรียนของคุณ';

  static String ov2NameHint(ContentLocale locale) =>
      isEnglish(locale) ? 'Your name' : 'ชื่อของคุณ';

  static String ov2ContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ต่อไป';

  static String ov2Skip(ContentLocale locale) =>
      isEnglish(locale) ? 'Skip' : 'ข้าม';

  static String aboutYouSurveyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'A little about you' : 'ขอรู้จักคุณอีกนิด';

  static String ov2AboutYouTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'A little more\nabout you' : 'ขอรู้จักคุณอีกนิด';

  static String aboutYouSurveySubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'This helps us understand who we are building for.'
          : 'ช่วยให้เรารู้จักผู้เรียนมากขึ้น';

  static String ov2AboutYouSubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Helps us understand our learners. You can skip this.'
          : 'ช่วยให้เราเข้าใจผู้เรียนมากขึ้น ไม่ตอบก็ได้';

  static String aboutYouSurveyGenderHeading(ContentLocale locale) =>
      isEnglish(locale) ? 'Gender' : 'เพศ';

  static String aboutYouSurveyAgeHeading(ContentLocale locale) =>
      isEnglish(locale) ? 'Age' : 'อายุ';

  static String ov2AboutYouAgeHeading(ContentLocale locale) =>
      isEnglish(locale) ? 'Age range' : 'ช่วงอายุ';

  static String aboutYouSurveyContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ต่อไป';

  static String aboutYouSurveySkip(ContentLocale locale) =>
      isEnglish(locale) ? 'Skip' : 'ข้าม';

  static String aboutYouSurveySaving(ContentLocale locale) =>
      isEnglish(locale) ? 'Saving...' : 'กำลังบันทึก...';

  static String aboutYouSurveySaveFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? "Couldn't save. Please try again."
          : 'บันทึกไม่สำเร็จ ลองอีกครั้งนะ';

  static String aboutYouGenderLabel(String gender, ContentLocale locale) {
    switch (gender) {
      case 'female':
        return isEnglish(locale) ? 'Female' : 'ผู้หญิง';
      case 'male':
        return isEnglish(locale) ? 'Male' : 'ผู้ชาย';
      case 'prefer_not_say':
        return isEnglish(locale) ? 'Prefer not to say' : 'ไม่ระบุ';
      default:
        return gender;
    }
  }

  static String aboutYouAgeRangeLabel(String ageRange, ContentLocale locale) {
    switch (ageRange) {
      case 'under_18':
        return isEnglish(locale) ? 'Under 18' : 'ต่ำกว่า 18';
      case '18_24':
        return '18–24';
      case '25_34':
        return '25–34';
      case '35_44':
        return '35–44';
      case '45_plus':
        return isEnglish(locale) ? '45 or older' : '45 ปีขึ้นไป';
      default:
        return ageRange;
    }
  }

  static String acquisitionSourceSurveyTitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'How did you hear about\nBanana English?'
          : 'คุณรู้จัก Banana English\nจากไหน?';

  static String acquisitionSourceSurveySubtitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Pick the closest answer'
          : 'เลือกคำตอบที่ใกล้เคียงที่สุด';

  static String acquisitionSourceSurveyContinueCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ต่อไป';

  static String acquisitionSourceSurveySaving(ContentLocale locale) =>
      isEnglish(locale) ? 'Saving...' : 'กำลังบันทึก...';

  static String acquisitionSourceSurveySaveFailed(ContentLocale locale) =>
      isEnglish(locale)
          ? "Couldn't save. Please try again."
          : 'บันทึกไม่สำเร็จ ลองอีกครั้งนะ';

  static String acquisitionSourceOptionLabel(
    String source,
    ContentLocale locale,
  ) {
    switch (source) {
      case 'tiktok':
        return 'TikTok';
      case 'facebook':
        return 'Facebook';
      case 'instagram':
        return 'Instagram';
      case 'threads':
        return 'Threads';
      case 'friend_line':
        return isEnglish(locale) ? 'Friend / LINE' : 'เพื่อนแนะนำ / LINE';
      case 'google':
        return 'Google';
      case 'app_store':
        return 'App Store / Google Play';
      case 'other':
        return isEnglish(locale) ? 'Other' : 'อื่น ๆ';
      default:
        return source;
    }
  }

  /// Onboarding v2 shows sources in two columns, so these need to be short.
  static String ov2SourceShortLabel(String source, ContentLocale locale) =>
      switch (source) {
        'friend_line' =>
          isEnglish(locale) ? 'Friend / LINE' : 'เพื่อน / LINE',
        'app_store' => isEnglish(locale) ? 'App store' : 'แอพสโตร์',
        _ => acquisitionSourceOptionLabel(source, locale),
      };

  static String ov2DetailShortLabel(String detail, ContentLocale locale) =>
      switch (detail) {
        'creator' => isEnglish(locale) ? 'Creator' : 'ครีเอเตอร์',
        'organic' => isEnglish(locale) ? 'Browsing' : 'เลื่อนเจอเอง',
        _ => acquisitionDetailOptionLabel(detail, locale),
      };

  static String acquisitionDetailSurveyTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'How did you see us there?' : 'เห็นเราแบบไหน?';

  static String acquisitionDetailOptionLabel(
    String detail,
    ContentLocale locale,
  ) {
    switch (detail) {
      case 'ad':
        return isEnglish(locale) ? 'Ad / sponsored' : 'โฆษณา';
      case 'creator':
        return isEnglish(locale) ? 'Creator / influencer' : 'ครีเอเตอร์ / อินฟลู';
      case 'friend_share':
        return isEnglish(locale) ? 'Friend shared' : 'เพื่อนแชร์มา';
      case 'organic':
        return isEnglish(locale) ? 'Browsing / For You' : 'เลื่อนเจอ / For You';
      case 'other':
        return isEnglish(locale) ? 'Other' : 'อื่น ๆ';
      default:
        return detail;
    }
  }

  static String englishLevelOptionTitle(String level, ContentLocale locale) {
    switch (level) {
      case 'beginner':
        return isEnglish(locale) ? 'Beginner' : 'เริ่มต้น';
      case 'elementary':
        return isEnglish(locale) ? 'Elementary' : 'พื้นฐาน';
      case 'intermediate':
        return isEnglish(locale) ? 'Intermediate' : 'ปานกลาง';
      case 'advanced':
        return isEnglish(locale) ? 'Advanced' : 'ดี';
      default:
        return level;
    }
  }

  static String englishLevelOptionSubtitle(String level, ContentLocale locale) {
    switch (level) {
      case 'beginner':
        return isEnglish(locale)
            ? 'I know some English words'
            : 'รู้คำศัพท์ภาษาอังกฤษอยู่บ้าง';
      case 'elementary':
        return isEnglish(locale)
            ? 'I can say simple sentences'
            : 'สามารถพูดเป็นประโยคง่าย ๆ ได้';
      case 'intermediate':
        return isEnglish(locale)
            ? 'I can chat about everyday topics'
            : 'สามารถสนทนาเรื่องง่าย ๆ ได้';
      case 'advanced':
        return isEnglish(locale)
            ? 'I can communicate fairly fluently'
            : 'สามารถสื่อสารภาษาอังกฤษได้ค่อนข้างคล่อง';
      default:
        return '';
    }
  }

  static String settingsNotifGranted(ContentLocale locale) =>
      isEnglish(locale) ? 'Notifications enabled ✓' : 'เปิดการแจ้งเตือนแล้ว ✓';

  static String settingsNotifDenied(ContentLocale locale) => isEnglish(locale)
      ? 'Notifications are off — enable them in device settings'
      : 'การแจ้งเตือนถูกปิด — เปิดได้ในการตั้งค่าเครื่อง';

  static String notificationOffTitle(ContentLocale locale) => isEnglish(locale)
      ? 'Turn on notifications'
      : 'เปิดการแจ้งเตือน';

  static String notificationOffBody(ContentLocale locale) => isEnglish(locale)
      ? 'Notifications are off. Turn them on in Settings so reminders can reach you.'
      : 'การแจ้งเตือนปิดอยู่ เปิดในตั้งค่าเครื่องเพื่อให้การเตือนส่งถึงคุณ';

  static String notificationOffInterestBody(ContentLocale locale) =>
      isEnglish(locale)
          ? 'We’ll remind you 10 minutes before it starts. Turn on notifications first.'
          : 'จะเตือนก่อนเริ่ม 10 นาที เปิดการแจ้งเตือนก่อนนะ';

  static String notificationOffOpenCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Turn on' : 'ไปเปิด';

  static String notificationOffLaterCta(ContentLocale locale) =>
      isEnglish(locale) ? 'Not now' : 'ไว้ทีหลัง';

  static String settingsNotifUndetermined(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Notification permission not answered yet'
          : 'ยังไม่ได้ตอบคำขอแจ้งเตือน';

  static String settingsNotifError(ContentLocale locale) => isEnglish(locale)
      ? 'Could not request notification permission'
      : 'ขอสิทธิ์แจ้งเตือนไม่สำเร็จ';

  static String settingsChatOpenFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not open chat: $error'
          : 'เปิดแชทไม่สำเร็จ: $error';

  static String settingsPrivacyOpenFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not open Privacy Policy: $error'
          : 'เปิดนโยบายความเป็นส่วนตัวไม่สำเร็จ: $error';

  static String settingsRateOpenFailed(Object error, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Could not open Play Store: $error'
          : 'เปิด Play Store ไม่สำเร็จ: $error';

  static String settingsTierLabel(int level, ContentLocale locale) {
    if (isEnglish(locale)) {
      if (level <= 2) return 'Beginner';
      if (level <= 5) return 'Intermediate';
      return 'Advanced';
    }
    if (level <= 2) return 'เริ่มต้น';
    if (level <= 5) return 'ปานกลาง';
    return 'ขั้นสูง';
  }

  static String settingsLevelBadge(int level, ContentLocale locale) =>
      isEnglish(locale) ? 'Lv. $level' : 'เลเวล $level';

  static String settingsNotEnoughSeeds(ContentLocale locale) =>
      isEnglish(locale) ? 'Not enough Gems' : 'Gems ไม่พอ';

  static String settingsNotEnoughSeedsBody(
    int neededMore,
    String name,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'You need $neededMore more Gems\nto unlock $name.'
          : 'คุณต้องการอีก $neededMore Gems\nเพื่อปลดล็อก $name';

  static String settingsNotEnoughPerfectStars(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Not enough Perfect Stars ⭐'
          : 'Perfect Stars ไม่พอ ⭐';

  static String settingsNotEnoughPerfectStarsBody(
    int neededMore,
    String name,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'You need $neededMore more Perfect Stars\nto unlock $name.'
          : 'คุณต้องการอีก $neededMore Perfect Stars\nเพื่อปลดล็อก $name';

  static String settingsUnlockAvatarTitle(
    String name,
    ContentLocale locale,
  ) =>
      isEnglish(locale) ? 'Unlock $name?' : 'ปลดล็อก $name?';

  static String settingsUnlockAvatarBody(int cost, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Spend $cost Gems to unlock this character'
          : 'ใช้ $cost Gems เพื่อปลดล็อกตัวละครนี้';

  static String settingsUnlockAvatarBodyWithPerfectStars(
    int cost,
    int minPerfectStars,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'Requires $minPerfectStars Perfect Stars and $cost Gems'
          : 'ต้องมี Perfect Stars $minPerfectStars ดวง และใช้ $cost Gems';

  static String settingsUnlock(ContentLocale locale) =>
      isEnglish(locale) ? 'Unlock' : 'ปลดล็อก';

  static String settingsUnlockSuccess(String name, ContentLocale locale) =>
      isEnglish(locale) ? 'Unlocked $name!' : 'ปลดล็อก $name แล้ว!';

  static String settingsUnlockFailed(Object error, ContentLocale locale) =>
      isEnglish(locale) ? 'Unlock failed: $error' : 'ปลดล็อกไม่สำเร็จ: $error';

  static String settingsComingSoonSection(ContentLocale locale) =>
      isEnglish(locale) ? 'Coming Soon' : 'เร็วๆ นี้';

  static String settingsUploadPhoto(ContentLocale locale) =>
      isEnglish(locale) ? 'Upload Photo' : 'อัปโหลดรูป';

  static String settingsUploadPhotoSub(ContentLocale locale) =>
      isEnglish(locale) ? 'Use your own photo' : 'ใช้รูปของคุณเอง';

  static String settingsGenerateAiAvatar(ContentLocale locale) =>
      isEnglish(locale) ? 'Generate AI Avatar' : 'สร้าง Avatar ด้วย AI';

  static String settingsGenerateAiAvatarSub(ContentLocale locale) =>
      isEnglish(locale) ? 'Create your own style' : 'สร้างสไตล์ของคุณเอง';

  static String settingsSocialAvatar(ContentLocale locale) =>
      isEnglish(locale) ? 'Social Avatar' : 'Avatar จากโซเชียล';

  static String settingsSocialAvatarSub(ContentLocale locale) =>
      isEnglish(locale) ? 'Coming in a future update' : 'จะมาในอัปเดตถัดไป';

  static String settingsAvatarSelected(ContentLocale locale) =>
      isEnglish(locale) ? 'Selected' : 'กำลังใช้';

  static String settingsRarityStarterSub(ContentLocale locale) =>
      isEnglish(locale) ? 'Ready to use' : 'เริ่มต้นใช้งานได้เลย';

  static String settingsRarityRareSub(ContentLocale locale) =>
      isEnglish(locale) ? 'Unlock with Gems' : 'ปลดล็อกด้วย Gems';

  static String settingsRarityLegendarySub(ContentLocale locale) =>
      isEnglish(locale) ? 'Unlock with Gems' : 'ปลดล็อกด้วย Gems';

  // --- Referral ---

  static String referralBananaCount(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? '$count banana${count == 1 ? '' : 's'}'
          : '$count ลูก';

  static String referralInviteCardTitle(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Invite friends, get Pro free'
          : 'ชวนเพื่อน รับ Pro ฟรี';

  static String referralInviteCardSubtitle(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Get $count days of Pro per friend who buys'
          : 'รับ Pro $count วัน ต่อเพื่อนที่ซื้อสมาชิก';

  static String referralShareMessage({
    required String code,
    required int bonus,
    required String link,
    required ContentLocale locale,
  }) =>
      isEnglish(locale)
          ? "Let's practice speaking English together on Banana English! "
              'Use code $code to get $bonus free bananas 🍌\n'
              '$link'
          : 'มาเรียนพูดภาษาอังกฤษกับ Banana English ด้วยกัน! '
              'ใช้โค้ด $code รับกล้วยฟรี $bonus ลูก 🍌\n'
              '$link';

  static String referralCodeCopied(ContentLocale locale) =>
      isEnglish(locale) ? 'Code copied' : 'คัดลอกโค้ดแล้ว';

  static String referralInviteTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Invite friends for Pro' : 'ชวนเพื่อนรับ Pro';

  static String referralShareOther(ContentLocale locale) =>
      isEnglish(locale) ? 'Share another way' : 'แชร์ช่องทางอื่น';

  static String referralHeroTitle(ContentLocale locale) => isEnglish(locale)
      ? 'Invite friends to learn — get Pro free for 30 days'
      : 'ชวนเพื่อนมาเรียน รับ Pro ฟรี 30 วัน';

  static String referralHeroSubtitle(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'When a friend buys Pro or Pro Max, you get $count days of Pro'
          : 'เมื่อเพื่อนซื้อ Pro หรือ Pro Max คุณได้ Pro $count วัน';

  static String referralYouGet(ContentLocale locale) =>
      isEnglish(locale) ? 'You get' : 'คุณรับ';

  static String referralFriendGets(ContentLocale locale) =>
      isEnglish(locale) ? 'Friend gets' : 'เพื่อนรับ';

  static String referralRewardWhen(
    int lessons,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'You get Pro days when your friend buys a membership'
          : 'คุณได้วัน Pro เมื่อเพื่อนซื้อสมาชิกสำเร็จ';

  static String referralStepsTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Invite in 3 easy steps' : 'ชวนง่าย ๆ ใน 3 ขั้นตอน';

  static String referralStepSend(ContentLocale locale) => isEnglish(locale)
      ? 'Send your link or code'
      : 'ส่งลิงก์หรือโค้ดให้เพื่อน';

  static String referralStepFriendUses(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'They confirm the code and get a $count% coupon'
          : 'เพื่อนยืนยันโค้ด รับคูปองส่วนลด $count%';

  static String referralStepYouEarn(
    int lessons,
    int reward,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'When they buy Pro / Pro Max, you get $reward days of Pro'
          : 'เมื่อเพื่อนซื้อ Pro / Pro Max คุณได้ Pro $reward วัน';

  static String referralYourCode(ContentLocale locale) =>
      isEnglish(locale) ? 'Your code' : 'โค้ดของคุณ';

  static String referralCopy(ContentLocale locale) =>
      isEnglish(locale) ? 'Copy' : 'คัดลอก';

  static String referralInviteLine(ContentLocale locale) =>
      isEnglish(locale) ? 'Invite via LINE' : 'ชวนเพื่อนผ่าน LINE';

  static String referralFriendsInvited(ContentLocale locale) =>
      isEnglish(locale) ? 'Friends you invited' : 'เพื่อนที่คุณชวน';

  static String referralMonthProgress(
    int earned,
    int cap,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? 'This month $earned / $cap'
          : 'เดือนนี้ $earned / $cap';

  static String referralInviteFirst(ContentLocale locale) => isEnglish(locale)
      ? 'No friends yet. Invite your first one'
      : 'ยังไม่มีเพื่อนที่ชวน ชวนคนแรกเลย';

  static String referralNewFriend(ContentLocale locale) =>
      isEnglish(locale) ? 'New friend' : 'เพื่อนใหม่';

  static String referralMonthCapReached(ContentLocale locale) =>
      isEnglish(locale) ? 'Reward already granted' : 'ให้รางวัลแล้ว';

  static String referralLessonProgress(
    int progress,
    int required,
    ContentLocale locale,
  ) =>
      isEnglish(locale)
          ? '$progress/$required lessons'
          : '$progress/$required บท';

  static String referralFriendWaitingPurchase(ContentLocale locale) =>
      isEnglish(locale) ? 'Waiting for purchase' : 'รอเพื่อนสมัครสมาชิก';

  static String referralFriendPurchased(ContentLocale locale) =>
      isEnglish(locale)
          ? 'Purchased — Pro days unlocked'
          : 'ซื้อแล้ว — ได้วัน Pro';

  static String referralLoadFailed(ContentLocale locale) =>
      isEnglish(locale) ? 'Could not load' : 'โหลดข้อมูลไม่สำเร็จ';

  static String referralTryAgain(ContentLocale locale) =>
      isEnglish(locale) ? 'Try again' : 'ลองใหม่';

  static String referralYourFriend(ContentLocale locale) =>
      isEnglish(locale) ? 'Your friend' : 'เพื่อนของคุณ';

  static String referralFriendJoined(String name, ContentLocale locale) =>
      isEnglish(locale) ? '$name bought a plan!' : '$name สมัครสมาชิกแล้ว!';

  static String referralRewardThanks(int amount, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Thanks for inviting a friend.\nYou got $amount days of Pro.'
          : 'ขอบคุณที่ชวนเพื่อนมาเรียน\nคุณได้ Pro $amount วัน';

  static String referralRewardThanksGems(int gems, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Thanks for inviting a friend.\nYou got $gems Gems.'
          : 'ขอบคุณที่ชวนเพื่อนมาเรียน\nคุณได้ $gems Gems';

  static String referralKeepLearning(ContentLocale locale) =>
      isEnglish(locale) ? 'Keep learning' : 'ไปเรียนต่อ';

  static String referralInviteAnother(ContentLocale locale) =>
      isEnglish(locale) ? 'Invite another friend' : 'ชวนเพื่อนอีกคน';

  static String referralEnterCode(ContentLocale locale) =>
      isEnglish(locale) ? 'Enter a friend code' : 'กรอกโค้ดเพื่อน';

  static String referralGetBananas(int count, ContentLocale locale) =>
      isEnglish(locale) ? 'Get a $count% coupon' : 'รับคูปอง $count%';

  static String referralOwnCode(ContentLocale locale) => isEnglish(locale)
      ? "You can't use your own code"
      : 'ใช้โค้ดของตัวเองไม่ได้นะ';

  static String referralNotEligible(int lessons, ContentLocale locale) =>
      isEnglish(locale)
          ? 'This account already has a membership, so a friend code can\'t be used'
          : 'บัญชีนี้เป็นสมาชิกอยู่แล้ว จึงใช้โค้ดเพื่อนไม่ได้';

  static String referralAlreadyClaimed(ContentLocale locale) =>
      isEnglish(locale)
          ? 'This account already used a friend code'
          : 'บัญชีนี้ใช้โค้ดเพื่อนไปแล้ว';

  static String referralNetworkError(ContentLocale locale) => isEnglish(locale)
      ? "Couldn't connect. Please try again."
      : 'เชื่อมต่อไม่ได้ ลองใหม่อีกครั้งนะ';

  static String referralCodeNotFound(ContentLocale locale) => isEnglish(locale)
      ? 'Code not found. Please check it again.'
      : 'ไม่พบโค้ดนี้ ลองเช็กอีกครั้งนะ';

  static String referralCodeTitle(ContentLocale locale) =>
      isEnglish(locale) ? 'Did a friend invite you?' : 'เพื่อนชวนคุณมาใช่ไหม?';

  static String referralCodeSubtitle(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'Enter their code and get $count free bananas right away'
          : 'ใส่โค้ดของเพื่อน รับกล้วยฟรี $count ลูกทันที';

  static String referralCodeFromLink(ContentLocale locale) => isEnglish(locale)
      ? "Found the code from your friend's link"
      : 'เจอโค้ดจากลิงก์ที่เพื่อนส่งมาแล้ว';

  static String referralCheckingCode(ContentLocale locale) =>
      isEnglish(locale) ? 'Checking code...' : 'กำลังตรวจโค้ด...';

  static String referralUseCode(ContentLocale locale) =>
      isEnglish(locale) ? 'Use code' : 'ใช้โค้ดเพื่อน';

  static String referralSkipCode(ContentLocale locale) =>
      isEnglish(locale) ? 'Skip for now' : 'ข้ามไปก่อน';

  static String referralClaimedTitle(int count, ContentLocale locale) =>
      isEnglish(locale)
          ? 'You got $count free bananas!'
          : 'ได้กล้วยฟรี $count ลูก!';

  static String referralClaimedBody(ContentLocale locale) => isEnglish(locale)
      ? 'Use it when you choose Pro or Pro Max. No need to enter the code again.'
      : 'ยืนยันโค้ดเพื่อนสำเร็จ ใช้คูปองตอนเลือกสมาชิกได้เลย';

  static String referralCouponReadyHint(ContentLocale locale) => isEnglish(
          locale)
      ? 'The coupon is on your account. You can buy later from Me / Settings.'
      : 'คูปองอยู่ในบัญชีของคุณแล้ว ไม่ต้องกรอกโค้ดอีกครั้ง';

  static String referralViewPlans(ContentLocale locale) =>
      isEnglish(locale) ? 'See Pro / Pro Max plans' : 'ดูแพ็ก Pro / Pro Max';

  static String referralUseLater(ContentLocale locale) =>
      isEnglish(locale) ? 'Maybe later' : 'ไว้ใช้ทีหลัง';

  static String referralCouponBadge(ContentLocale locale) =>
      isEnglish(locale) ? '10% coupon ready' : 'คูปอง 10% พร้อมใช้';

  static String referralContinue(ContentLocale locale) =>
      isEnglish(locale) ? 'Continue' : 'ไปต่อ';

  static String referralYouGetProDays(int days, ContentLocale locale) =>
      isEnglish(locale) ? '$days days Pro' : 'Pro $days วัน';

  static String referralFriendGetsCoupon(int percent, ContentLocale locale) =>
      isEnglish(locale) ? '$percent% off' : 'ส่วนลด $percent%';

  static String pickLocalized({
    required String th,
    required String en,
    required ContentLocale locale,
  }) {
    if (isEnglish(locale) && en.trim().isNotEmpty) return en;
    return th;
  }

  static List<String> pickGoals({
    required List<String> goalsTh,
    required List<String> goalsEn,
    required ContentLocale locale,
  }) {
    final goals = isEnglish(locale)
        ? _pickGoals(goalsEn, goalsTh)
        : _pickGoals(goalsTh, goalsEn);
    // Strip emoji so TTS never reads pictographs aloud.
    return goals.map(stripEmojisForTts).toList(growable: false);
  }

  static List<String> _pickGoals(
    List<String> primary,
    List<String> fallback,
  ) {
    if (primary.isNotEmpty) return primary;
    return fallback;
  }

  /// Removes emoji / pictographs from copy that is shown and narrated.
  static String stripEmojisForTts(String input) {
    return input
        .replaceAll(
          RegExp(
            r'[\u{1F100}-\u{1F1FF}\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
            unicode: true,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }
}
