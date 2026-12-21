---
name: burmese-pali-orthography
description: "Enforces Unicode canonical character order, medials, kinzi, stacked consonants and punctuation when writing Burmese or Pāḷi in Myanmar script. Use when generating, editing or checking Burmese (Myanmar) or Pāḷi text in Myanmar Unicode, including Zawgyi-to-Unicode fixes."
---

# Burmese & Pāḷi (Myanmar Script) Generation Rules

When generating Burmese or Pāḷi text in Myanmar Unicode (`U+1000`–`U+109F`), always output **strict Unicode canonical storage order**, never visual typing order or Zawgyi-One encodings.

## 1. Canonical Syllable Storage Order

Every Myanmar syllable MUST follow this exact code-point sequence:

1. **Base Consonant** (`က` `U+1000` – `အ` `U+1021`, or independent vowels `ဣ`, `ဤ`, `ဥ`, `ဦ`, `ဧ`, `ဩ`, `ဪ`)
2. **Stacked Subscript Consonant** (Pāḷi/loanwords only): Virama `္` (`U+1039`) + Subscript Consonant
3. **Medials** (must appear in this strict relative order):
   - Ya-pin `ျ` (`U+103B`)
   - Ya-yit `ြ` (`U+103C`)
   - Wa-hswe `ွ` (`U+103D`)
   - Ha-hto `ှ` (`U+103E`)
4. **Front Vowel (E-vowel)**: `ေ` (`U+1031`), stored AFTER consonant/medials, even though it renders visually to the left
5. **Upper/Lower Vowels** (upper before lower, so `ို` is `ိ` `U+102D` + `ု` `U+102F`, as in `ကို`):
   - Upper: `ိ` (`U+102D`), `ီ` (`U+102E`), `ဲ` (`U+1032`)
   - Lower: `ု` (`U+102F`), `ူ` (`U+1030`)
6. **Anusvara / Niggahīta**: `ံ` (`U+1036`)
7. **Right Vowel (Aa-vowel)**: `ာ` (`U+102C`) or tall `ါ` (`U+102B`)
8. **Final Consonant + Asat (Killer)**: Final Consonant + `်` (`U+103A`)
9. **Tone Marks** (must appear last in the syllable):
   - Aukmyit (creaky tone): `့` (`U+1037`)
   - Visarga (heavy tone): `း` (`U+1038`)

Also:

- **Kinzi** (`င` + `်` + `္`) is stored **before** the consonant it sits over, so it comes before step 1 of that syllable (see 2B).
- **Vowel + Asat with no final consonant** is allowed: `တော်` is `တ` + `ေ` + `ာ` + `်`.
- **Asat before aukmyit (Win Metta rule):** store `်` (`U+103A`) before `့` (`U+1037`), the order keyboards type and renderers expect (`င့်` is `င` + `်` + `့`). Strict Unicode NFC would swap them (combining classes: `U+1037` = 7, `U+103A` = 9), so do not run NFC over text where this order matters, and do not "correct" it to `U+1037` + `U+103A`.
- **Not yet checked against UTN #11 (open):** a review suggested the right vowel (`ာ` `ါ`, step 7) is stored before anusvara (`ံ`, step 6). Words with both are rare. Check Unicode Technical Note #11 before relying on either order.

### Critical Ordering Examples

- **ကြောင်း** (_reason_): `က` + `ြ` (`U+103C`) + `ေ` (`U+1031`) + `ာ` (`U+102C`) + `င` + `်` (`U+103A`) + `း` (`U+1038`)
- **မြှင့်** (_to raise_): `မ` + `ြ` (`U+103C`) + `ှ` (`U+103E`) + `င` + `်` (`U+103A`) + `့` (`U+1037`)
- **နိဒ္ဒေသ** (_exposition_): `န` + `ိ` + `ဒ` + `္` (`U+1039`) + `ဒ` + `ေ` (`U+1031`) + `သ`

---

## 2. Pāḷi-Specific Rules in Myanmar Script

### A. Stacked Consonants (Pāḷi Ligatures & Geminates)

Use **Virama** (`္` `U+1039`), NOT Asat (`်` `U+103A`), to stack a consonant beneath the preceding consonant:

- **Geminates (doubled consonants):** `က္က` (kka), `စ္စ` (cca), `တ္တ` (tta), `ဒ္ဒ` (dda), `န္န` (nna), `ပ္ပ` (ppa), `ဗ္ဗ` (bba), `မ္မ` (mma), `လ္လ` (lla), `ဿ` (`U+103F`, ssa).
- **Aspirated clusters:** `က္ခ` (kkha), `ဂ္ဃ` (ggha), `စ္ဆ` (ccha), `ဇ္ဈ` (jjha), `ဋ္ဌ` (ṭṭha), `ဍ္ဎ` (ḍḍha), `တ္ထ` (ttha), `ဒ္ဓ` (ddha), `ပ္ဖ` (ppha), `ဗ္ဘ` (bbha).
- **Nasal + Stop clusters** (the `င` cluster, ṅga, is a Kinzi: see 2B): `ဉ္စ` (ñca), `ဉ္ဇ` (ñja), `ဏ္ဍ` (ṇḍa), `န္တ` (nta), `န္ဒ` (nda), `မ္ပ` (mpa), `မ္ဗ` (mba).
- **Special Pāḷi Ligatures:**
  - `ဉာ` (`U+1009` + `U+102C`) for _ñā_ (as in `ဉာဏ်`). Words such as `ပညာ` and `ဝိညာဏ်` use `ည` (`U+100A`), not `ဉ`.
  - `ဋ္ဌ` (`U+100B` + `U+1039` + `U+100C`) for _ṭṭha_ (as in `ကမ္မဋ္ဌာန်း`).
  - `ဏ္ဌ` (`U+100F` + `U+1039` + `U+100C`) for _ṇṭha_.

### B. Kinzi (`င်္`) Formation & Placement

When nasal `င` (`U+1004`) precedes another consonant in Pāḷi (e.g., _Saṅgha_, _Maṅgala_, _Saṅkhāra_), it forms a **Kinzi** sitting above the following consonant:

- **Exact code-point sequence:** `င` (`U+1004`) + **Asat** `်` (`U+103A`) + **Virama** `္` (`U+1039`) + `[Following Consonant]`
- **Examples:**
  - _Saṅgha_: `သ` + `င` + `်` + `္` + `ဃ` → **သင်္ဃ** (this Kinzi spelling is also used; the niggahīta spelling `သံဃ` / `သံဃာ` of 2D is the other. Both are valid, keep whichever the source uses)
  - _Maṅgala_: `မ` + `င` + `်` + `္` + `ဂ` + `လ` + `ာ` → **မင်္ဂလာ**
  - _Saṅkhāra_: `သ` + `င` + `်` + `္` + `ခ` + `ါ` + `ရ` → **သင်္ခါရ**

### C. Tall `ါ` (`U+102B`) vs. Standard `ာ` (`U+102C`)

The two signs are the same vowel sound. The choice is only spelling, for readability: the short `ာ` joined to the round letters `ခ ဂ င ဒ ပ ဝ` is hard to read, so they take the tall `ါ`. With `ေ` the pair is `ေါ` (tall) and `ော` (short). The rule was decided by the Win Metta Tech Lead on 2026-12-20 and 2026-12-21, following the printed Sixth Synod books (a machine reading of the KBRL and DhammaDownload scans plus the Tech Lead's own look), not VRI or CST text. VRI's Myanmar script is generated from a Devanagari master and is not a reliable reference for printed spelling. The evidence table is in `winmetta-myanmar-ocr/docs/analyses/2026-12-21-aa-tall-short/`.

- **Tall `ါ` only in these contexts** (each also with `ေ`):
  - Plain base `ခ ဂ င ဒ ပ ဝ` with no medial: `ခါ ဂါ ငါ ဒါ ပါ ဝါ`, `ခေါ် ဒေါ် ပေါင်း`, and in words such as `ပါရမီ`, `ဒါန`, `မဖြစ်ပါ`.
  - The pairs `ဒွ ခွ ဝှ`: `ဒွါရ`, `ခွါ`, `ဇိဝှါ`. They are the only medial exceptions (small samples: ဒွ 112 of 235, ခွ 40 of 46, ဝှ 47 of 55; modern dictionary prose writes `ခွ` mostly short, 73 tall against 193 short, and Gemini's language review also called `ခွါ` wrong, so expect pushback and cite the decision).
  - The stacks `ဒ္ဓ ပ္ပ ဂ္ဂ ဒ္ဒ ပ္ဖ ဂ္ဃ` and the kinzi stacks `င်္ခ င်္ဂ`: `သဒ္ဓါ`, `သဒ္ဒါ`, `သင်္ခါရ`.
- **Short `ာ` everywhere else:**
  - Every other medial (`ချာ ခြာ ပျာ ပြာ ဖွာ`, `ချော ခြောက် ပျော် ပြော နှောက်`, `ဒြာ ဂြာ`).
  - Every other consonant (`တာ ကာ အာ မာ`, `ကြာ`, `မြန်မာ`, `မင်္ဂလာ`), and plain `ဓ` (`ဓာတ်`, `ဓာတု`: never tall in print).
  - Every other stack, including `က္ခ` (`သိက္ခာ`, not `သိက္ခါ`), `မ္ပ`, `န္ဓ`, `တ္တ န္တ မ္မ ဋ္ဌ ဗ္ဗ စ္ဆ န္န တ္ထ`, and the kinzi stacks `င်္ဃ င်္က`.
- **Burmese lexical exception: `အဓိပ္ပာယ်` keeps the short `ာ`** although `ပ္ပ` is tall (decided by the Tech Lead; the dictionary data writes the word both ways, and no Myanmar Language Commission source was checked). In Pāḷi text the rule applies: `အဓိပ္ပါယော`, `သပ္ပါယ`. Burmese can have other lexicalised exceptions to the top-letter rule; `ခွ` is a candidate (Pāḷi print is tall, modern Burmese prose mostly short) but is not decided.
- **`ကာ`, not `ကါ`, is the normal spelling.** `က` + `ါ` is a valid sequence and fine in a typing drill that practises the `ါ` key, but never write it in ordinary text or a word.
- **Provisional (no print occurrences):** plain `င` is tall (`ငါ`) by the Tech Lead's decision, but it occurs in no root-text volume. `မ္ဓ ယ္ဓ ရ္ဓ` are short by analogy. `ဂ္ဃ` is tall on weak evidence.
- **Not tested:** `ဈ`, `ဇ္ဈ`, `ဏ္ဏ`, `ဋ္ဋ`, `ဍ္ဍ`, `င်္ချ`. Readings are unanchored and short, but nobody has looked. Keep the spelling the source text uses, and ask when you have to choose.

### D. Niggahīta (`ံ` `U+1036`) vs. Final Nasals (`န်` / `မ်`)

- In **pure Pāḷi** words/verses, use `ံ` (`U+1036`) for word-final _-ṃ_ (e.g., `ဗုဒ္ဓံ`, `ဓမ္မံ`, `သံဃံ`, `သရဏံ ဂစ္ဆာမိ`).
- In **Burmese-assimilated Pāḷi nouns**, use the orthographic final consonant + Asat (`U+103A`) (e.g., `နိဗ္ဗာန်`, `ဈာန်`, `သတိပဋ္ဌာန်`, `ဝိညာဏ်`, `ကုသိုလ်`).

---

## 3. Punctuation, Numerals & Spacing

- **Word & Phrase Spacing:** Burmese does not put spaces between every word. Use spaces (`U+0020`) only between **phrases, clauses, or semantic chunks** to aid readability.
- **Punctuation:**
  - `၊` (`U+104A`, _Pote Phyat_): Comma / minor clause pause.
  - `။` (`U+104B`, _Pote Ma_): Period / full stop at the end of a sentence or Pāḷi gāthā line.
  - Never substitute ASCII `/` or `?` or `||` for `၊` and `။`.
- **Numerals:** Use Myanmar digits (`၀ ၁ ၂ ၃ ၄ ၅ ၆ ၇ ၈ ၉`, `U+1040`–`U+1049`) in Burmese prose and Pāḷi section numbering. Do not confuse Myanmar zero `၀` (`U+1040`) with the consonant `ဝ` (`U+101D`).

---

## 4. Forbidden Anti-Patterns (Self-Check Before Output)

1. **Never place `ေ` (`U+1031`) before the base consonant** (e.g., `ေမတ္တာ` typed visually instead of `မေတ္တာ`).
2. **Never use Asat (`်` `U+103A`) alone to stack consonants** (use Virama `္` `U+1039`).
3. **Never write Kinzi without both Asat and Virama** (`င` + `်` + `္`).
4. **Never output Zawgyi-specific encodings**: visually reordered text (E-vowel typed before the consonant), and the code points in `U+1060`–`U+1097`, which are real characters of other Myanmar-script languages (Karen, Shan and others) that Zawgyi repurposes for Burmese stacked or width-variant forms. `U+103B` (Ya-pin) is a standard Unicode medial, so keep using it.
5. **Never confuse `ဉ` (`U+1009`, nya-galay) with `ဥ` (`U+1025`, independent vowel u)**: for example, write `ဥပေက္ခာ` (with `ဥ`) and `ဉာဏ်` / `ပညာ` (with `ဉ` / `ည`).

---

## Sources

Checked 2026-11-26; the tall-aa rule in section 2C was rechecked on 2026-12-20. The code points and the storage order follow the Unicode Standard's Myanmar block (`U+1000`–`U+109F`). The tall-aa, niggahīta and Pāḷi spelling rules are Win Metta's house conventions, supplied by the team and not yet reviewed by a native Burmese reader. When a rule here conflicts with the Unicode chart, follow the chart and report the conflict.
