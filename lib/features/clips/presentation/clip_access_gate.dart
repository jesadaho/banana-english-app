import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../membership/presentation/membership_routes.dart';
import '../clip_analytics.dart';
import '../data/clips_repository.dart';
import 'clips_style.dart';

/// Practice lock for one clip page (Remote Config `clips_lock_enabled`):
/// Dictation, Shadowing and word meanings unlock together — free for the
/// first 3 clips and for Pro Max, otherwise 🍌2 for that clip for the rest
/// of the day (Thailand time; the server remembers it).
class ClipAccessGate extends ChangeNotifier {
  ClipAccessGate({
    required this.clipId,
    required this.repo,
    required this.enabled,
  });

  final String clipId;
  final ClipsRepository repo;

  /// Remote Config flag; off = everything open, no requests.
  final bool enabled;

  ClipAccess? access;
  bool busy = false;

  /// The check request failed: don't lock practice on our own error.
  bool _failedOpen = false;

  bool get unlocked =>
      !enabled || _failedOpen || (access?.unlocked ?? false);

  /// Locked and known to be payable (show the unlock card).
  bool get showCard =>
      enabled && access?.status == ClipAccessStatus.locked;

  Future<ClipAccess?>? _inflight;

  /// One request at a time; a second caller waits for the same answer.
  Future<ClipAccess?> _call({required bool spend}) {
    return _inflight ??= _send(spend: spend).whenComplete(() => _inflight = null);
  }

  Future<ClipAccess?> _send({required bool spend}) async {
    busy = true;
    notifyListeners();
    try {
      final next = await repo.unlock(
        clipId,
        spend: spend,
        token: access?.token ?? repo.unlockTokens[clipId],
      );
      access = next;
      final token = next.token;
      if (next.unlocked && token != null) {
        repo.unlockTokens[clipId] = token;
      }
      return next;
    } catch (_) {
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Check without paying. Unlocks right away when free / Pro Max.
  Future<ClipAccess?> check() async {
    if (unlocked) return access;
    final a = await _call(spend: false);
    if (a == null && access == null) {
      _failedOpen = true;
      notifyListeners();
    }
    return a;
  }

  /// Pay 🍌2.
  Future<ClipAccess?> pay() => _call(spend: true);

  /// The page closed. A banana unlock now lasts the whole day on the server,
  /// so the token stays for word meanings when the clip is opened again.
  void release() {}
}

void _gateLog(
  BuildContext context,
  ClipAccessGate gate,
  String event,
  Map<String, Object?> extra,
) {
  try {
    final analytics = ProviderScope.containerOf(context, listen: false)
        .read(analyticsServiceProvider);
    logClipEventWith(analytics, event, {
      'clip_id': gate.clipId,
      'free_left': gate.access?.freeLeft,
      'banana_balance': gate.access?.bananaBalance,
      ...extra,
    });
  } catch (_) {}
}

/// Opening a locked feature: unlocked → true. Not enough bananas → the
/// standard "กล้วยไม่พอ" sheet (with Pro Max) → false. Locked but payable →
/// false (the caller shows its unlock UI).
Future<bool> clipGateCheck(
  BuildContext context,
  ClipAccessGate gate, {
  required String trigger,
}) async {
  if (gate.unlocked) return true;
  final a = await gate.check();
  if (context.mounted) {
    _gateLog(context, gate, ClipEvents.lockChecked, {
      'trigger': trigger,
      'result': a == null
          ? 'error'
          : a.unlocked
              ? (a.kind ?? 'unlocked')
              : a.status.name,
    });
    if (a?.status == ClipAccessStatus.locked) {
      _gateLog(context, gate, ClipEvents.lockViewed, {'trigger': trigger});
    }
  }
  if (a == null) {
    // Network error: don't block practice on our own failure.
    return true;
  }
  if (a.unlocked) return true;
  if (a.status == ClipAccessStatus.insufficient && context.mounted) {
    await showOutOfBananasSheet(context, cost: a.cost);
  }
  return false;
}

/// Pay from an unlock button. Refreshes the banana balance; shows the
/// "กล้วยไม่พอ" sheet if the balance dropped meanwhile.
Future<bool> clipGatePay(
  BuildContext context,
  WidgetRef ref,
  ClipAccessGate gate, {
  String trigger = 'practice',
}) async {
  HapticFeedback.selectionClick();
  _gateLog(context, gate, ClipEvents.unlockClicked, {
    'trigger': trigger,
    'banana_cost': gate.access?.cost,
  });
  final a = await gate.pay();
  if (a == null) {
    if (context.mounted) {
      _gateLog(context, gate, ClipEvents.unlockFailed,
          {'trigger': trigger, 'reason': 'error'});
    }
    return false;
  }
  if (a.unlocked) {
    if (context.mounted) {
      _gateLog(context, gate, ClipEvents.unlocked, {
        'trigger': trigger,
        'kind': a.kind,
        'banana_cost': a.kind == 'banana' ? a.cost : 0,
      });
    }
    ref.invalidate(userProfileProvider);
    return true;
  }
  if (context.mounted) {
    _gateLog(context, gate, ClipEvents.unlockFailed,
        {'trigger': trigger, 'reason': a.status.name});
  }
  if (a.status == ClipAccessStatus.insufficient && context.mounted) {
    await showOutOfBananasSheet(context, cost: a.cost);
  }
  return false;
}

/// Blurs [child] until the clip is unlocked; shows the unlock card on top
/// when the learner can pay (mock: ปลดล็อกการฝึก).
class ClipPracticeLock extends ConsumerWidget {
  const ClipPracticeLock({
    super.key,
    required this.gate,
    required this.english,
    required this.child,
    this.trigger = 'practice',
  });

  /// Analytics: dictation | shadowing.
  final String trigger;
  final ClipAccessGate gate;
  final bool english;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListenableBuilder(
      listenable: gate,
      builder: (context, _) {
        if (gate.unlocked) return child;
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: 0.6,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
            if (gate.showCard)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: ClipUnlockCard(
                    gate: gate,
                    english: english,
                    trigger: trigger,
                  ),
                ),
              )
            else if (gate.busy)
              const Center(child: CircularProgressIndicator()),
          ],
        );
      },
    );
  }
}

/// Banana circle + cost, same as the games' start buttons.
class ClipBananaCost extends StatelessWidget {
  const ClipBananaCost({super.key, required this.cost});

  final int cost;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: ClipColors.yellowSoft,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/images/home/banana_icon.webp',
              width: 20,
              height: 20,
              errorBuilder: (_, __, ___) =>
                  Text('🍌', style: AppTheme.emoji(16)),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$cost',
            style: AppTheme.latin(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: ClipColors.ink,
            ),
          ),
        ],
      );
}

class ClipUnlockButton extends ConsumerWidget {
  const ClipUnlockButton({
    super.key,
    required this.gate,
    required this.english,
    this.onUnlocked,
    this.trigger = 'practice',
  });

  final String trigger;

  final ClipAccessGate gate;
  final bool english;
  final VoidCallback? onUnlocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListenableBuilder(
      listenable: gate,
      builder: (context, _) => PrimaryButton(
        label: english ? 'Unlock practice' : 'ปลดล็อกการฝึก',
        enabled: !gate.busy,
        leading: ClipBananaCost(cost: gate.access?.cost ?? 2),
        onPressed: gate.busy
            ? null
            : () async {
                final ok =
                    await clipGatePay(context, ref, gate, trigger: trigger);
                if (ok) onUnlocked?.call();
              },
      ),
    );
  }
}

class ClipUnlockCard extends ConsumerWidget {
  const ClipUnlockCard({
    super.key,
    required this.gate,
    required this.english,
    this.trigger = 'practice',
  });

  final String trigger;

  final ClipAccessGate gate;
  final bool english;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final balance = gate.access?.bananaBalance ??
        ref.watch(userProfileProvider).valueOrNull?.bananaBalance;
    Widget chip(String t) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F0E8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            t,
            style: style(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF7D6A55),
            ),
          ),
        );
    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
      decoration: BoxDecoration(
        color: ClipColors.bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEFE5D3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2A4A3718),
            blurRadius: 40,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: ClipColors.yellowSoft,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/images/home/banana_icon.webp',
              width: 34,
              height: 34,
              errorBuilder: (_, __, ___) =>
                  Text('🍌', style: AppTheme.emoji(26)),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            english ? 'Unlock practice' : 'ปลดล็อกการฝึก',
            style: style(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: ClipColors.brown,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            english
                ? 'Unlock once to practise everything in this clip all day'
                : 'ใช้กล้วยครั้งเดียว ฝึกคลิปนี้ได้ทุกอย่างทั้งวัน',
            textAlign: TextAlign.center,
            style: style(
              fontSize: 12,
              color: const Color(0xFF8A7E70),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              chip(english ? 'Dictation' : 'ฝึกฟัง'),
              chip(english ? 'Shadowing' : 'พูดตาม'),
              chip(english ? 'Word meanings' : 'ดูความหมายคำ'),
            ],
          ),
          const SizedBox(height: 16),
          ClipUnlockButton(gate: gate, english: english, trigger: trigger),
          if (balance != null) ...[
            const SizedBox(height: 9),
            Text(
              english ? 'You have 🍌 $balance' : 'คุณมี 🍌 $balance',
              style: style(fontSize: 11, color: const Color(0xFF9A8E7E)),
            ),
          ],
          TextButton(
            onPressed: () {
              _gateLog(context, gate, ClipEvents.upgradeClicked,
                  {'trigger': trigger, 'from': 'unlock_card'});
              unawaited(context.push(MembershipRoutes.plansFor()));
            },
            child: Text(
              english
                  ? '✦ Pro Max needs no bananas ›'
                  : '✦ Pro Max ไม่ต้องใช้กล้วย ›',
              style: style(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFA07C1E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Word tapped while locked: the word + blurred meaning + unlock button
/// (mock "ดูความหมาย · ยังไม่ปลดล็อก"). Returns true once unlocked.
Future<bool> showClipWordLockSheet({
  required BuildContext context,
  required ClipAccessGate gate,
  required String word,
  required bool english,
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: ClipColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              word,
              style: AppTheme.latin(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF2B1D12),
              ),
            ),
            const SizedBox(height: 10),
            // Placeholder lines under a blur — the real meaning loads after unlocking.
            ExcludeSemantics(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Opacity(
                  opacity: 0.6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ความหมายภาษาไทยของคำนี้',
                        style: AppTheme.thai(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: ClipColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'An example sentence using this word.',
                        style: AppTheme.latin(fontSize: 13, color: ClipColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ClipUnlockButton(
                gate: gate,
                english: english,
                trigger: 'word',
                onUnlocked: () => Navigator.of(sheetContext).pop(true),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}
