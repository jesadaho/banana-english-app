/// The onboarding's first word. Short words come back in many spellings, and
/// from a Thai mouth sometimes in Thai letters.
bool saidHello(String heard) => RegExp(
      r"\b(h[aeu]l+o+w?|hey|hi|yellow|halo)\b|ฮัล?โหล|เฮล?โล|ฮาโล|ฮัลโล",
      caseSensitive: false,
    ).hasMatch(heard);
