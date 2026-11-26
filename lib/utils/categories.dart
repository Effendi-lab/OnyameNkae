/// Central definitions of prayer category names and sub-groupings.
///
/// Keeping these in one place means a category rename in the seed JSON only
/// needs updating here, instead of in every screen that references it.
class PrayerCategories {
  // ── Section-level categories ──
  static const nnaponNnaMpae = 'Nnapɔn Nna Mpae';
  static const ahintasemArabic = 'Ahintasɛm - Arabic Fa No';
  static const beNguaYemiKuaefami = 'Be Ngua Yemi Kuaefami';
  static const kokomiMunyuhi = 'Kɔkɔmi Munyuhi';
  static const nnianim = 'Nnianim';

  // ── Nnapɔn Nna Mpae sub-groups ──
  static const akonkye = 'Akɔnkye';
  static const ayaresaMpaeTenten = 'Ayaresa Mpae Tenten';
  static const ahmadAdansePonNo = 'Ahmad Adanse Pon No';
  static const nawRuz = 'Naw Rúz';
  static const nsraMpae = 'Nsra Mpae';
  static const ohyeMpae = 'Ɔhyɛ Mpae';

  // ── Dangme (Be Ngua Yemi) sub-groups ──
  static const ahmadDaaseYemiKuaefami = 'Ahmad Daase Yemi Kuaefami';
  static const jehaHeNawRuz = 'Jeha-He (Naw Rúz)';
  static const mlaaKuaefami = 'Mlaa Kuaefami';
  static const ngmaNyemi = 'Ngma Nyɛmi';
  static const slamiKuaefami = 'Slami Kuaefami';

  // ── Kɔkɔmi Munyuhi sub-groups ──
  static const kokomiMunyuhiArabic =
      'Kɔkɔmi Munyuhi - Blɔhe Kake: Ngɛ Alabiki Gbi Mi';
  static const kokomiMunyuhiPersian =
      'Kɔkɔmi Munyuhi - Enyɔne: Kɛ Je Persian Gbi Mi';
}

/// Sub-group definitions for Nnapɔn Nna Mpae, mapping each sub-group heading
/// to the prayer-title prefixes that belong under it.
///
/// The map order defines the display order of the sub-groups.
const nnaponSubGroups = <String, List<String>>{
  PrayerCategories.akonkye: ['AKƆNKYE'],
  PrayerCategories.ayaresaMpaeTenten: ['AYARESA MPAE TENTEN'],
  PrayerCategories.ahmadAdansePonNo: ['AHMAD ADANSE PON NO'],
  PrayerCategories.nawRuz: ['NAW-RUZ', 'NAW-RÚZ'],
  PrayerCategories.nsraMpae: ['NSRA MPAE'],
  PrayerCategories.ohyeMpae: [
    'ƆHYƐ MPAE AHOROW ABIESA NO',
    'ƆHYƐ MPAE TIATIAA',
    'ƆHYƐ MPAE ADATAM',
    'ƆHYƐ MPAE TENTEN',
  ],
};

/// Categories that are displayed under a section heading on the home screen
/// and therefore hidden from the regular (flat) category list.
const hiddenCategoryNames = <String>{
  PrayerCategories.akonkye,
  PrayerCategories.ayaresaMpaeTenten,
  PrayerCategories.ahmadAdansePonNo,
  PrayerCategories.nawRuz,
  PrayerCategories.nsraMpae,
  PrayerCategories.ohyeMpae,
  PrayerCategories.jehaHeNawRuz,
  PrayerCategories.ahmadDaaseYemiKuaefami,
  PrayerCategories.slamiKuaefami,
  PrayerCategories.kokomiMunyuhiArabic,
  PrayerCategories.kokomiMunyuhiPersian,
  PrayerCategories.mlaaKuaefami,
  PrayerCategories.ngmaNyemi,
};

/// Sub-groups shown under the "Be Ngua Yemi Kuaefami" section (Dangme).
const beNguaSubGroups = <String>[
  PrayerCategories.ahmadDaaseYemiKuaefami,
  PrayerCategories.jehaHeNawRuz,
  PrayerCategories.mlaaKuaefami,
  PrayerCategories.ngmaNyemi,
  PrayerCategories.slamiKuaefami,
];

/// Sub-groups shown under the "Kɔkɔmi Munyuhi" section (Dangme).
const kokomiMunyuhiSubGroups = <String>[
  PrayerCategories.kokomiMunyuhiArabic,
  PrayerCategories.kokomiMunyuhiPersian,
];

/// Single-prayer sub-groups: tapping these opens the prayer detail directly
/// instead of an intermediate category list.
const singlePrayerSubGroups = <String>{
  PrayerCategories.ayaresaMpaeTenten,
  PrayerCategories.ahmadAdansePonNo,
  PrayerCategories.ahmadDaaseYemiKuaefami,
};
