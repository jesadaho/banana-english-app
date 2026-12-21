import 'package:banana_english/core/services/groq_stt_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GroqSttService.buildPrompt', () {
    test('long sentences avoid full target utterance bias', () {
      const target = "I'm a little tired today.";
      final prompt = GroqSttService.buildPrompt(
        expectedWords: [target],
        likelyPhrase: target,
      );

      expect(prompt, isNot(contains('Target utterance: $target')));
      expect(prompt, isNot(contains('Vocab hints: $target')));
      expect(prompt, contains('Key words:'));
    });

    test('short phrases keep strong target bias', () {
      const target = 'boarding pass';
      final prompt = GroqSttService.buildPrompt(likelyPhrase: target);

      expect(prompt, contains('Target utterance: $target. $target. $target.'));
    });

    test('DeepInfra short phrases repeat only the target', () {
      expect(
        GroqSttService.buildDeepinfraPrompt(likelyPhrase: 'rice'),
        'rice. rice. rice.',
      );
      expect(
        GroqSttService.buildDeepinfraPrompt(likelyPhrase: 'tea.'),
        'tea. tea. tea.',
      );
      expect(
        GroqSttService.buildDeepinfraPrompt(
          likelyPhrase: 'Teacher. Teacher is a job.',
        ),
        'Teacher. Teacher. Teacher.',
      );
      expect(
        GroqSttService.buildDeepinfraPrompt(
          likelyPhrase: "I'm a little tired today.",
        ),
        "I'm a little tired today.",
      );
    });

    test('DeepInfra sends the target hint before a caller prompt', () {
      expect(
        GroqSttService.deepinfraRequestPrompt(
          prompt: GroqSttService.thaiAccentContext,
          likelyPhrase: 'tea',
        ),
        'tea. tea. tea.',
      );
      expect(
        GroqSttService.deepinfraRequestPrompt(
          prompt: GroqSttService.nameSpellingPrompt('M A Y A'),
        ),
        GroqSttService.nameSpellingPrompt('M A Y A'),
      );
      expect(
        GroqSttService.deepinfraHintMissedShortTarget(
          cleaned: 'RIC.',
          likelyPhrase: 'rice',
        ),
        isTrue,
      );
      expect(
        GroqSttService.deepinfraHintMissedShortTarget(
          cleaned: 'Rice.',
          likelyPhrase: 'rice',
        ),
        isFalse,
      );
    });

    test('OpenRouter transcription pins Groq and sends the target hint', () {
      final body = GroqSttService.openRouterTranscriptionBody(
        audioBase64: 'abc',
        format: GroqSttService.audioFormatFromFilename('recording.wav'),
        model: 'openai/whisper-large-v3-turbo',
        language: 'en',
        prompt: GroqSttService.deepinfraRequestPrompt(likelyPhrase: 'tea'),
      );

      expect(body['provider'], {
        'only': ['groq'],
        'allow_fallbacks': false,
      });
      expect(body['prompt'], 'tea. tea. tea.');
      expect(body['input_audio'], {'data': 'abc', 'format': 'wav'});
      expect(body['timestamp_granularities'], ['word']);
      expect(
        GroqSttService.audioFormatFromFilename('recording.m4a'),
        'm4a',
      );
    });
  });

  group('GroqSttService name spelling', () {
    test('detects letter-spaced names and builds a spelling prompt', () {
      expect(GroqSttService.isNameSpellingTarget('M A Y A'), isTrue);
      expect(GroqSttService.isNameSpellingTarget('Maya'), isFalse);
      expect(GroqSttService.isNameSpellingTarget("What's your name?"), isFalse);
      final prompt = GroqSttService.nameSpellingPrompt('M A Y A');
      expect(prompt, startsWith(GroqSttService.thaiAccentContext));
      expect(prompt, contains('letter by letter'));
      expect(prompt, contains('M A Y A'));
    });
  });

  group('GroqSttService.cleanTranscript', () {
    test('strips leading prompt echo', () {
      const raw =
          "Thai learner practicing spoken English I'm a little tired today";
      final cleaned = GroqSttService.cleanTranscript(
        raw,
        likelyPhrase: "I'm a little tired today.",
      );

      expect(cleaned, "I'm a little tired today");
    });

    test('strips vocab hint labels', () {
      const raw = 'Vocab hints: tired, little. I feel great today';
      final cleaned = GroqSttService.cleanTranscript(raw);

      expect(cleaned, 'I feel great today');
    });

    test('keeps Thai speech', () {
      expect(GroqSttService.cleanTranscript('สวัสดีครับ'), 'สวัสดีครับ');
      expect(GroqSttService.containsSpokenTokens('ผมชื่อเจษฎา'), isTrue);
      expect(GroqSttService.containsSpokenTokens('   ...'), isFalse);
    });

    test('trims low-confidence leading words', () {
      final cleaned = GroqSttService.cleanTranscript(
        'uh hello there',
        words: [
          const SttWordResult(word: 'uh', start: 0.02, segmentAvgLogprob: -1.2),
          const SttWordResult(
            word: 'hello',
            start: 0.4,
            segmentAvgLogprob: -0.2,
          ),
          const SttWordResult(
            word: 'there',
            start: 0.7,
            segmentAvgLogprob: -0.2,
          ),
        ],
      );

      expect(cleaned, 'hello there');
    });
  });

  group('GroqSttService.looksLikeNoSpeechRecording', () {
    test('skips a short tap without calling STT', () {
      expect(
        GroqSttService.looksLikeNoSpeechRecording(
          duration: const Duration(milliseconds: 180),
          amplitudeSamples: 1,
          peakDb: -20,
          floorDb: -30,
        ),
        isTrue,
      );
    });

    test('skips true silence even on a long hold', () {
      expect(
        GroqSttService.looksLikeNoSpeechRecording(
          duration: const Duration(seconds: 2),
          amplitudeSamples: 20,
          peakDb: -52,
          floorDb: -58,
        ),
        isTrue,
      );
    });

    test('skips flat ambient noise that is not speech', () {
      expect(
        GroqSttService.looksLikeNoSpeechRecording(
          duration: const Duration(seconds: 2),
          amplitudeSamples: 20,
          peakDb: -32,
          floorDb: -36,
        ),
        isTrue,
      );
    });

    test('keeps a real utterance', () {
      expect(
        GroqSttService.looksLikeNoSpeechRecording(
          duration: const Duration(seconds: 2),
          amplitudeSamples: 20,
          peakDb: -14,
          floorDb: -38,
          audioByteLength: 8000,
        ),
        isFalse,
      );
    });
  });

  group('GroqSttService.minimalSentencePrompt', () {
    test('uses accent context plus key words only', () {
      final prompt = GroqSttService.minimalSentencePrompt(
        "I'm a little tired today.",
      );

      expect(prompt, startsWith(GroqSttService.thaiAccentContext));
      expect(prompt, contains('Key words:'));
      expect(prompt, isNot(contains("I'm a little tired today.")));
    });
  });

  group('GroqSttService.keepsSpokenTargetDespitePromptlessMiss', () {
    test('keeps a loud tea take when the second pass hears nothing', () {
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'Tea.',
          likelyPhrase: 'tea',
          peakDb: -14,
        ),
        isTrue,
      );
    });

    test('still drops a quiet take that only echoes the target', () {
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'tea',
          likelyPhrase: 'tea',
          peakDb: -32,
        ),
        isFalse,
      );
    });

    test('does not keep a different word', () {
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'coffee',
          likelyPhrase: 'tea',
          peakDb: -12,
        ),
        isFalse,
      );
    });

    test('does not keep a quiet expected Thank you after a promptless miss', () {
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'Thank you.',
          likelyPhrase: 'Thank you!',
          peakDb: -40,
        ),
        isFalse,
      );
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'Thank you.',
          likelyPhrase: null,
          peakDb: -40,
        ),
        isFalse,
      );
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'Thanks',
          likelyPhrase: null,
          peakDb: -40,
        ),
        isFalse,
      );
    });

    test('keeps a loud Thank you after a promptless miss', () {
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'Thank you.',
          likelyPhrase: 'Thank you!',
          peakDb: -12,
        ),
        isTrue,
      );
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'Thank you.',
          likelyPhrase: null,
          peakDb: -12,
        ),
        isFalse,
      );
    });

    test('still drops a quiet unexpected Thank you after a promptless miss', () {
      expect(
        GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
          cleaned: 'Thank you.',
          likelyPhrase: null,
          peakDb: -40,
        ),
        isFalse,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination('Thank you.', peakDb: -40),
        isTrue,
      );
    });

    test('still drops thanks for watching, you, and um', () {
      for (final filler in ['Thanks for watching!', 'you', 'um']) {
        expect(
          GroqSttService.looksLikeSilenceHallucination(filler, peakDb: -12),
          isTrue,
        );
        expect(
          GroqSttService.keepsSpokenTargetDespitePromptlessMiss(
            cleaned: filler,
            likelyPhrase: filler,
            peakDb: -40,
          ),
          isFalse,
        );
      }
    });
  });

  group('GroqSttService.looksLikeSilenceHallucination', () {
    test('rejects common Whisper silence fillers', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          "I'm not sure what I'm saying",
        ),
        isTrue,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination("I'm not sure what to say."),
        isTrue,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination('Thanks for watching!'),
        isTrue,
      );
    });

    test('keeps real learner replies', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination("I'm from Thailand."),
        isFalse,
      );
      expect(GroqSttService.looksLikeSilenceHallucination('Hello'), isFalse);
    });

    test('Thank you on a quiet take with no expected phrase is dropped', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination('Thank you.', peakDb: -40),
        isTrue,
      );
      expect(GroqSttService.looksLikeSilenceHallucination('Bye.'), isTrue);
    });

    test('Thank you is kept when the lesson expects it', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Thank you.',
          likelyPhrase: 'Thank you!',
          peakDb: -40,
        ),
        isFalse,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Thanks',
          expectedWords: const ['thanks', 'welcome'],
        ),
        isFalse,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Bye bye',
          expectedWords: const ['bye bye', 'see you'],
        ),
        isFalse,
      );
    });

    test('Emoji Speak Music is kept when it is the answer', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Music.',
          likelyPhrase: 'Music',
          peakDb: -40,
        ),
        isFalse,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination('Music', peakDb: -40),
        isTrue,
      );
    });

    test('Subtitles is kept when the vocab drill expects it', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Subtitles.',
          likelyPhrase: 'Subtitles',
          peakDb: -40,
        ),
        isFalse,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination('Subtitles', peakDb: -12),
        isFalse,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination('Subtitles', peakDb: -40),
        isTrue,
      );
    });

    test('a word inside the expected sentence is not enough', () {
      for (final heard in ['so', 'oh', 'bye']) {
        expect(
          GroqSttService.looksLikeSilenceHallucination(
            heard,
            likelyPhrase: heard == 'bye'
                ? 'Okay, bye bye, see you!'
                : 'Thank you so much, oh wow',
            peakDb: -40,
          ),
          isTrue,
          reason: heard,
        );
      }
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Thank you',
          likelyPhrase: 'Thank you so much',
          peakDb: -40,
        ),
        isTrue,
      );
    });

    test('Thank you is kept when the take was loud speech', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination('Thank you.', peakDb: -12),
        isFalse,
      );
    });

    test('GCP Thank you is trusted; Thanks for watching never is', () {
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Thank you',
          trustShortReplies: true,
        ),
        isFalse,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination(
          'Thanks for watching!',
          likelyPhrase: 'Thanks for watching',
          peakDb: -5,
          trustShortReplies: true,
        ),
        isTrue,
      );
      expect(
        GroqSttService.looksLikeSilenceHallucination('you', peakDb: -5),
        isTrue,
      );
    });
  });
}
