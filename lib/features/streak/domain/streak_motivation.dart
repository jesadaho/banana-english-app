import '../../../domain/entities/entities.dart';

String streakMotivationMessage(int streakDays) {
  if (streakDays == 1) {
    return 'ยอดเรียนวันแรกมันร้อนแรง! ขอแค่เรียนทุกวัน\n'
        'ไฟดวงนี้ก็จะไม่มีวันดับ 💛';
  }

  if (streakDays < 7) {
    return 'เก่งมาก! ไฟ streak ยังลุกโชนต่อเนื่อง\n'
        'มาเรียนต่อกันพรุ่งนี้นะ 💛';
  }

  if (streakDays == 7) {
    return 'ครบ 1 สัปดาห์แล้ว! นิสัยดีๆ แบบนี้\n'
        'จะพาคุณไปไกลแน่นอน 🔥';
  }

  if (streakDays < 30) {
    return 'สุดยอดมาก! คุณรักษาไฟ streak ได้อย่างต่อเนื่อง\n'
        'เก่งกว่าเมื่อวานอีกแล้ว 💪';
  }

  return 'ระดับตำนาน! การเรียนต่อเนื่องแบบนี้\n'
      'คือพลังที่จะทำให้คุณเก่งอังกฤษอย่างแท้จริง 🏆';
}

String streakEncouragementSubtitle(int streakDays) {
  if (streakDays == 1) return 'สู้ต่อไปเก่งมาก!';
  if (streakDays < 7) return 'ไฟยังลุกโชนอยู่!';
  if (streakDays < 30) return 'นิสัยดีมากเลย!';
  return 'ระดับตำนาน!';
}

bool shouldShowStreakScreen(SessionRewardSummary? rewards) {
  if (rewards == null) return false;
  if (rewards.streakIncreased != null) return rewards.streakIncreased!;
  return rewards.streakDays != rewards.previousStreakDays;
}
