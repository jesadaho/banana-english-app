import '../../../domain/entities/entities.dart';

class WeeklyAddonView {
  const WeeklyAddonView({
    required this.kind,
    required this.title,
    required this.desc,
    required this.route,
    required this.icon,
  });

  final String kind;
  final String title;
  final String desc;
  final String route;
  final String icon;

  factory WeeklyAddonView.fromJson(Map<String, dynamic> json) {
    return WeeklyAddonView(
      kind: json['kind'] as String? ?? '',
      title: (json['titleTh'] as String?) ?? (json['title'] as String?) ?? '',
      desc: (json['descTh'] as String?) ?? (json['desc'] as String?) ?? '',
      route: json['route'] as String? ?? '/train',
      icon: json['icon'] as String? ?? 'star',
    );
  }
}

class WeeklyReportView {
  const WeeklyReportView({
    required this.weekKey,
    required this.segment,
    required this.templateId,
    required this.locale,
    required this.title,
    required this.body,
    required this.dateLabel,
    required this.displayName,
    required this.sentences,
    required this.minutes,
    required this.words,
    required this.speakSessions,
    required this.lessonsCompleted,
    required this.activeDays,
    required this.activeDayCount,
    required this.streakDays,
    required this.streakRecord,
    required this.addons,
    required this.firstWeek,
    required this.compare,
    required this.deltas,
    this.languageLevel,
    this.chapter,
    this.chapterName,
    this.chapterProgress,
    this.remainingLessons,
    this.chapterComplete = false,
  });

  final String weekKey;
  final String segment;
  final String templateId;
  final String locale;
  final String title;
  final String body;
  final String dateLabel;
  final String displayName;
  final String? languageLevel;
  final int sentences;
  final int minutes;
  final int words;
  final int speakSessions;
  final int lessonsCompleted;
  final String activeDays;
  final int activeDayCount;
  final int streakDays;
  final bool streakRecord;
  final List<WeeklyAddonView> addons;
  final bool firstWeek;
  final bool compare;
  final WeeklyDeltas deltas;
  final int? chapter;
  final String? chapterName;
  final int? chapterProgress;
  final int? remainingLessons;
  final bool chapterComplete;

  bool get hideAchievementPill =>
      sentences == 0 && words > 0 && addons.isEmpty;

  WeeklyHero hero() {
    if (firstWeek) {
      return WeeklyHero(
        eyebrow: 'สัปดาห์แรกคุณพูดไปแล้ว',
        eyebrowEn: 'You spoke in your first week',
        value: sentences,
        unit: 'ประโยค',
        unitEn: 'sentences',
      );
    }
    if (sentences == 0 && words > 0) {
      return WeeklyHero(
        eyebrow: 'สัปดาห์นี้คุณเก็บไปแล้ว',
        eyebrowEn: 'You collected this week',
        value: words,
        unit: 'คำใหม่',
        unitEn: 'new words',
      );
    }
    if (sentences == 0) {
      return WeeklyHero(
        eyebrow: 'สัปดาห์นี้คุณมาเรียนแล้ว',
        eyebrowEn: 'You showed up this week',
        value: activeDayCount,
        unit: 'วัน',
        unitEn: 'days',
      );
    }
    return WeeklyHero(
      eyebrow: 'สัปดาห์นี้คุณพูดไปแล้ว',
      eyebrowEn: 'You spoke this week',
      value: sentences,
      unit: 'ประโยค',
      unitEn: 'sentences',
    );
  }

  String shareCaption({required bool english}) {
    if (english) {
      return 'This week I spoke $sentences sentences on Banana English 🍌';
    }
    return 'อาทิตย์นี้ฉันพูดไป $sentences ประโยคบน Banana English 🍌';
  }

  factory WeeklyReportView.fromJson(Map<String, dynamic> json) {
    final payload = json['payload'] is Map<String, dynamic>
        ? json['payload'] as Map<String, dynamic>
        : json;
    final rawAddons = payload['addons'];
    return WeeklyReportView(
      weekKey: json['weekKey'] as String? ?? payload['weekKey'] as String? ?? '',
      segment: json['segment'] as String? ?? '',
      templateId: json['templateId'] as String? ?? '',
      locale: json['locale'] as String? ?? 'th',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      dateLabel: payload['dateLabel'] as String? ?? '',
      displayName: payload['displayName'] as String? ?? '',
      languageLevel: payload['languageLevel'] as String?,
      sentences: _int(payload['sentences']),
      minutes: _int(payload['minutes']),
      words: _int(payload['words']),
      speakSessions: _int(payload['speakSessions']),
      lessonsCompleted: _int(payload['lessonsCompleted']),
      activeDays: payload['activeDays'] as String? ?? '',
      activeDayCount: _int(payload['activeDayCount']),
      streakDays: _int(payload['streakDays']),
      streakRecord: payload['streakRecord'] == true,
      addons: rawAddons is List
          ? rawAddons
              .whereType<Map<String, dynamic>>()
              .map(WeeklyAddonView.fromJson)
              .toList()
          : const [],
      firstWeek: payload['firstWeek'] == true,
      compare: payload['compare'] == true,
      deltas: WeeklyDeltas.fromJson(
        payload['deltas'] is Map<String, dynamic>
            ? payload['deltas'] as Map<String, dynamic>
            : const {},
      ),
      chapter: payload['chapter'] as int?,
      chapterName: payload['chapterName'] as String?,
      chapterProgress: payload['chapterProgress'] as int?,
      remainingLessons: payload['remainingLessons'] as int?,
      chapterComplete: payload['chapterComplete'] == true,
    );
  }
}

class WeeklyDeltas {
  const WeeklyDeltas({
    this.minutes = 0,
    this.speakSessions = 0,
    this.words = 0,
    this.lessonsCompleted = 0,
  });

  final int minutes;
  final int speakSessions;
  final int words;
  final int lessonsCompleted;

  factory WeeklyDeltas.fromJson(Map<String, dynamic> json) {
    return WeeklyDeltas(
      minutes: _int(json['minutes']),
      speakSessions: _int(json['speakSessions']),
      words: _int(json['words']),
      lessonsCompleted: _int(json['lessonsCompleted']),
    );
  }
}

class WeeklyHero {
  const WeeklyHero({
    required this.eyebrow,
    required this.eyebrowEn,
    required this.value,
    required this.unit,
    required this.unitEn,
  });

  final String eyebrow;
  final String eyebrowEn;
  final int value;
  final String unit;
  final String unitEn;
}

class WeeklyInboxCardData {
  const WeeklyInboxCardData({
    required this.title,
    required this.body,
    required this.route,
    required this.segment,
    required this.templateId,
    required this.weekKey,
    this.sentences,
    this.minutes,
    this.words,
    this.activeDays,
    this.archive = false,
  });

  final String title;
  final String body;
  final String route;
  final String segment;
  final String templateId;
  final String weekKey;
  final int? sentences;
  final int? minutes;
  final int? words;
  final String? activeDays;
  final bool archive;

  bool get showDayBar =>
      !archive && (activeDays?.isNotEmpty ?? false) && segment != 'idle';

  bool get showNumbers =>
      !archive &&
      segment != 'idle' &&
      (sentences != null || minutes != null || words != null);

  bool get isIdle => segment == 'idle';

  factory WeeklyInboxCardData.fromNotification(
    AppNotification item, {
    bool archive = false,
  }) {
    final data = item.data ?? const {};
    return WeeklyInboxCardData(
      title: item.title,
      body: item.body,
      route: data['route'] ?? item.route ?? '/train',
      segment: data['segment'] ?? '',
      templateId: data['templateId'] ?? '',
      weekKey: data['weekKey'] ?? '',
      sentences: int.tryParse(data['sentences'] ?? ''),
      minutes: int.tryParse(data['minutes'] ?? ''),
      words: int.tryParse(data['words'] ?? ''),
      activeDays: data['activeDays'],
      archive: archive,
    );
  }
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}
