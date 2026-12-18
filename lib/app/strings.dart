import 'brand.dart';

/// Plain Dart translations (English `en`, Sinhala `si`). No code generation,
/// no extra packages. Missing Sinhala keys fall back to English.
///
/// NOTE: the Sinhala text is a first draft and must be reviewed by a native
/// speaker (ideally someone from the store) before going on the real screen.
class Strings {
  const Strings(this.lang);
  final String lang;
  bool get isSinhala => lang == 'si';

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (lang == 'si' ? _si[key] : null) ?? _en[key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return value;
  }

  String skin(String id) => t('skin.$id');
  String skinSub(String id) => t('skinSub.$id');
  String concern(String id) => t('concern.$id');
  String concernSub(String id) => t('concernSub.$id');
  String step(String name) => t('step.$name');
  String stepNumber(int n) => t('stepNumber', {'n': '$n'});
  String get allSteps => t('allSteps');

  String get otherLanguageName => lang == 'en' ? 'සිංහල' : 'English';

  double? lineHeight([double? enHeight]) =>
      lang == 'si' ? Brand.sinhalaLineHeight : enHeight;

  static const Map<String, String> en = _en;
  static const Map<String, String> si = _si;
  static const Set<String> documentedFallbacks = {
    'stepsTitle',
    'stepsHelp',
    'wholeRoutine',
    'noSuitableStep',
  };
}

const _en = <String, String>{
  'tagline': 'Find the skincare that suits you',
  'touchStart': 'Touch to start',
  'skinTitle': 'What is your skin type?',
  'skinHelp': 'Pick the one that feels most like your skin.',
  'skinSensitiveHint': 'Can be combined with the others',
  'concernsTitle': 'What would you like to improve?',
  'concernsHelp': 'Choose up to {max}.',
  'counter': '{n} of {max} chosen',
  'stepsTitle': 'Which steps do you need?',
  'stepsHelp': 'Choose one, several, or the whole routine.',
  'stepNumber': 'STEP {n}',
  'allSteps': 'STEPS 1–5',
  'wholeRoutine': 'Whole routine',
  'resultsTitle': 'Your suggested routine',
  'resultsHelp': 'Ask our team if you would like to try any of these.',
  'bestMatch': 'Best match',
  'routineTotal': 'Routine total',
  'selectedCount': 'Selected {n} of {total}',
  'totalLabel': 'Total',
  'selectToSeeTotal': 'Select products to see the total',
  'estimatedNote': 'Estimated total. Ask our team to complete your purchase.',
  'pricesUpdated': 'Prices updated {dateTime}',
  'doubleCleanse': 'Double cleanse',
  'doubleCleanseHint': 'Oil cleanser first, then your cleanser',
  'oilCleanser': 'Oil cleanser',
  'noOilCleanser': 'No oil cleanser available',
  'notInBrand': 'Not available in this brand',
  'brandRoutineHint': "Or choose a single brand's routine",
  'back': 'Back',
  'next': 'Next',
  'startOver': 'Start over',
  'seeResults': 'See results',
  'shelf': 'Find it at',
  'price': 'Rs. {price}',
  'priceFrom': 'From Rs. {price}',
  'patchTest':
      'Patch test any new product on a small area of skin first. If you have a skin condition or are pregnant, ask a doctor before trying new products.',
  'reasonSkin': 'Suitable for {skin} skin.',
  'reasonSensitive': 'Suitable for sensitive skin.',
  'reasonHelps': 'Helps with {list}.',
  'reasonRoutine': 'Selected for your routine.',
  'noResults':
      'We could not find a match for these choices. Please ask our team, they are happy to help.',
  'noSuitableStep':
      'No suitable {step} available right now, please ask our team.',
  'error': 'Something went wrong. Please ask our team for help.',
  'step.cleanser': 'Cleanser',
  'step.toner': 'Toner',
  'step.serum': 'Serum',
  'step.moisturiser': 'Moisturiser',
  'step.sunscreen': 'Sunscreen',
  'step.mask': 'Mask',
  'skin.oily': 'Oily',
  'skin.dry': 'Dry',
  'skin.combination': 'Combination',
  'skin.sensitive': 'Sensitive',
  'skin.normal': 'Normal',
  'skinSub.oily': 'Prone to shine throughout the day',
  'skinSub.dry': 'Feels tight, rough or flaky',
  'skinSub.combination': 'Oily T-zone, normal cheeks',
  'skinSub.sensitive': 'Easily irritated or reactive',
  'skinSub.normal': 'Balanced moisture and comfort',
  'concern.acne': 'Acne and breakouts',
  'concern.pores': 'Blackheads and open pores',
  'concern.pigmentation': 'Dark spots and pigmentation',
  'concern.dullness': 'Dullness and uneven tone',
  'concern.aging': 'Fine lines and wrinkles',
  'concern.darkcircles': 'Dark circles',
  'concern.dryness': 'Dryness and dehydration',
  'concern.redness': 'Redness and irritation',
  'concernSub.acne': 'Blemishes & active spots',
  'concernSub.pores': 'Congestion & texture',
  'concernSub.pigmentation': 'Sun spots & dark marks',
  'concernSub.dullness': 'Uneven tone & lack of glow',
  'concernSub.aging': 'Elasticity & fine lines',
  'concernSub.darkcircles': 'Under-eye discoloration',
  'concernSub.dryness': 'Dehydration & moisture barrier',
  'concernSub.redness': 'Flushing & skin barrier calm',
  'quizEntryTitle': 'Not sure? Find your skin type',
  'quizEntrySubtitle': 'Take a quick test',
  'quizTitle': 'Find your skin type',
  'quizSubtitle': 'How does your skin feel normally?',
  'quizIntro':
      'Ready for skincare tailored specifically to your needs? Take a quick test to discover your skin type and unlock personalized product recommendations!',
  'quizProgress': 'Question {n}',
  'yes': 'Yes',
  'no': 'No',
  'quizHelper': 'Answer based on how your skin usually feels after cleansing.',
  'quiz.q1': 'Does your skin get irritated when you use thick, heavy creams?',
  'quiz.q2': 'Do you have visibly large pores?',
  'quiz.q3': 'Do you have lots of blackheads and excess oil?',
  'quiz.q4': 'Does your hair get greasy quickly?',
  'quiz.q5': 'Do your cheeks and chin (U-zone) feel dry?',
  'quiz.q6': 'Does your skin feel tight after cleansing?',
  'quiz.q7': 'Does your forehead and nose (T-zone) get oily?',
  'quiz.q8': 'Does your skin often get flaky?',
  'quiz.q9': 'Does your skin usually feel dry and tight?',
  'quizConcernTitle': "What's your main skin concern?",
  'quizConcernSubtitle': 'Choose one skin concern that bothers you the most',
  'quiz.concern.sensitive': 'Sensitive',
  'quiz.concern.sensitive.s1': 'Becomes red and irritated easily',
  'quiz.concern.sensitive.s2': 'Often gets skin reaction and skin trouble',
  'quiz.concern.uneven': 'Uneven',
  'quiz.concern.uneven.s1': 'Has dark spots and pigmented skin',
  'quiz.concern.uneven.s2': 'Has dull and uneven tone',
  'quiz.concern.wrinkled': 'Wrinkled',
  'quiz.concern.wrinkled.s1': 'Reduced skin elasticity',
  'quiz.concern.wrinkled.s2': 'Has visible wrinkles and fine lines',
  'quizResultTitle': 'Your skin type is...',
  'quizResultDisclaimer':
      'This is a suggestion based on your answers. You can change it.',
  'continue': 'Continue',
  'chooseDifferentSkin': 'Choose a different skin type',
  'idleWarningTitle': 'Are you still there?',
  'idleWarningBody': 'Your choices will be cleared in {n} seconds.',
  'idleWarningStay': "I'm still here",
};

const _si = <String, String>{
  'tagline': 'ඔබේ සමට ගැළපෙන නිෂ්පාදන සොයාගන්න',
  'touchStart': 'ආරම්භ කිරීමට ස්පර්ශ කරන්න',
  'skinTitle': 'ඔබේ සමේ වර්ගය කුමක්ද?',
  'skinHelp': 'ඔබේ සමට වඩාත්ම සමාන එක තෝරන්න.',
  'skinSensitiveHint': 'අනෙක් වර්ග සමග එකතු කළ හැක.',
  'concernsTitle': 'ඔබට වැඩිදියුණු කර ගැනීමට අවශ්‍ය කුමක්ද?',
  'concernsHelp': 'උපරිම {max}ක් තෝරන්න.',
  'counter': '{max}න් {n}ක් තෝරා ඇත',
  'stepsTitle': 'ඔබට අවශ්‍ය පියවර මොනවාද?',
  'stepsHelp': 'එකක්, කිහිපයක් හෝ සියල්ල තොරන්න',
  'stepNumber': 'පියවර {n}', // TODO native speaker review
  'allSteps': 'පියවර 1–5', // TODO native speaker review
  'wholeRoutine': 'සියළු පියවර',
  'resultsTitle': 'ඔබට යෝජිත රටාව',
  'resultsHelp': 'මේවා අත්හදා බැලීමට අවශ්‍ය නම් අපගේ කණ්ඩායමෙන් විමසන්න.',
  'bestMatch': 'වඩාත් ගැලපෙන', // TODO native speaker review
  'routineTotal': 'මුළු මිල', // TODO native speaker review
  'selectedCount': 'තෝරාගත්: {total} න් {n}', // TODO native speaker review
  'totalLabel': 'මුළු මුදල', // TODO native speaker review
  'selectToSeeTotal': 'මුළු මුදල බැලීමට නිෂ්පාදන තෝරන්න', // TODO native speaker review
  'estimatedNote': 'ඇස්තමේන්තුගත මුළු මුදල. මිලදී ගැනීම සම්පූර්ණ කිරීමට අපගේ කණ්ඩායමෙන් විමසන්න.', // TODO native speaker review
  'pricesUpdated': 'මිල ගණන් යාවත්කාලීන කළේ {dateTime}', // TODO native speaker review
  'doubleCleanse': 'ද්විත්ව පිරිසිදු කිරීම', // TODO native speaker review
  'doubleCleanseHint': 'මුලින්ම තෙල් ක්ලෙන්සරය, ඉන්පසු ඔබේ ක්ලෙන්සරය', // TODO native speaker review
  'oilCleanser': 'තෙල් ක්ලෙන්සරය', // TODO native speaker review
  'noOilCleanser': 'තෙල් ක්ලෙන්සරයක් නොමැත', // TODO native speaker review
  'notInBrand': 'මෙම සන්නාමයේ නොමැත', // TODO native speaker review
  'brandRoutineHint': 'නැතහොත් එක සන්නාමයක රුටිනයක් තෝරන්න', // TODO native speaker review
  'back': 'ආපසු',
  'next': 'ඊළඟ',
  'startOver': 'නැවත ආරම්භ කරන්න',
  'seeResults': 'ප්‍රතිඵල බලන්න',
  'shelf': 'ස්ථානය',
  'price': 'රු. {price}', // TODO native speaker review
  'priceFrom': 'රු. {price} සිට', // TODO native speaker review
  'patchTest': 'නව නිෂ්පාදනයක් භාවිතයට පෙර සමේ කුඩා කොටසක පරීක්ෂා කරන්න. ඔබට සමේ රෝගයක් ඇත්නම් හෝ ගර්භණී නම් වෛද්‍යවරයකුගෙන් විමසන්න.',
  'reasonSkin': '{skin} සමට ගැළපේ.',
  'reasonSensitive': 'සංවේදී සමට ගැළපේ.', // TODO native speaker review
  'reasonHelps': '{list} සඳහා උපකාරී වේ.',
  'reasonRoutine': 'ඔබේ රුටිනයට තෝරා ඇත.', // TODO native speaker review
  'noResults': 'මෙම තේරීම්වලට ගැළපීමක් සොයාගත නොහැකි විය. කරුණාකර අපගේ කණ්ඩායමෙන් විමසන්න.',
  'error': 'යම් දෝෂයක් සිදු විය. කරුණාකර අපගේ කණ්ඩායමෙන් උදව් ඉල්ලන්න.',
  'step.cleanser': 'Cleanser',
  'step.toner': 'Toner',
  'step.serum': 'Serum',
  'step.moisturiser': 'Moisturiser',
  'step.sunscreen': 'Sunscreen',
  'step.mask': 'Mask',
  'skin.oily': 'තෙල් සහිත',
  'skin.dry': 'වියළි',
  'skin.combination': 'මිශ්‍ර',
  'skin.sensitive': 'සංවේදී',
  'skin.normal': 'සාමාන්‍ය',
  'skinSub.oily': 'දවස පුරා තෙල් ගතියක් ඇති වේ',
  'skinSub.dry': 'තද බවක්, රළු බවක් හෝ පොතු ගැලවීමක් දැනේ',
  'skinSub.combination': 'T-කලාපය තෙල් සහිතයි, කම්මුල් සාමාන්‍යයි',
  'skinSub.sensitive': 'පහසුවෙන් ප්‍රකෝප වන හෝ ප්‍රතික්‍රියා දක්වන',
  'skinSub.normal': 'සමබර තෙතමනය සහ සුවපහසුව',
  'concern.acne': 'කුරුලෑ සහ ළප කැලැල්',
  'concern.pores': 'කළු ලප සහ විවෘත සිදුරු',
  'concern.pigmentation': 'අදුරු පැළ්ළම් සහ සමේ වර්ණය වෙනස් වීම්',
  'concern.dullness': 'අඳුරු බව සහ අසමාන වර්ණය',
  'concern.aging': 'සිහින් ඉරි සහ රැලි',
  'concern.darkcircles': 'ඇස් වටා අඳුරු වළලු',
  'concern.dryness': 'වියළි බව සහ ජලහීනතාව',
  'concern.redness': 'රතු වීම',
  'concernSub.acne': 'ලප කැළැල් සහ බිබිලි',
  'concernSub.pores': 'සිරවුණු සිදුරු සහ රළු බව',
  'concernSub.pigmentation': 'හිරු එළිය නිසා ඇතිවන ලප සහ අඳුරු ලප',
  'concernSub.dullness': 'අසමාන පැහැය සහ පැහැපත් බව අඩු වීම',
  'concernSub.aging': 'ඇදෙනසුලු බව අඩු වීම සහ සිහින් රැලි',
  'concernSub.darkcircles': 'ඇස් යට අඳුරු වීම',
  'concernSub.dryness': 'විජලනය සහ තෙතමනය අඩු වීම',
  'concernSub.redness': 'රතු වීම සහ සමේ සංවේදී බව',
  'quizEntryTitle': 'නිශ්චිත නැද්ද? ඔබේ සමේ වර්ගය සොයාගන්න', // TODO native speaker review
  'quizEntrySubtitle': 'කෙටි පරීක්ෂණයක් කරන්න', // TODO native speaker review
  'quizTitle': 'ඔබේ සමේ වර්ගය සොයාගන්න', // TODO native speaker review
  'quizSubtitle': 'සාමාන්‍යයෙන් ඔබේ සමට කෙසේ දැනේද?', // TODO native speaker review
  'quizIntro': 'ඔබේ අවශ්‍යතාවලටම ගැළපෙන සම රැකවරණයට සූදානම්ද? ඔබේ සමේ වර්ගය සොයාගෙන ඔබටම වෙන්වූ නිෂ්පාදන නිර්දේශ ලබාගැනීමට කෙටි පරීක්ෂණය කරන්න!', // TODO native speaker review
  'quizProgress': '{n} වන ප්‍රශ්නය', // TODO native speaker review
  'yes': 'ඔව්', // TODO native speaker review
  'no': 'නැත', // TODO native speaker review
  'quizHelper': 'මුහුණ සේදීමෙන් පසු සාමාන්‍යයෙන් ඔබේ සමට දැනෙන ආකාරය අනුව පිළිතුරු දෙන්න.', // TODO native speaker review
  'quiz.q1': 'ඝන, බරැති මොයිස්චරයිසර් භාවිතා කරන විට ඔබේ සමේ බිබිලි හෝ ‍රතුවීම් ඇති වෙනවාද?', // TODO native speaker review
  'quiz.q2': 'ඔබේ මුහුණේ සිදුරු පැහැදිලිව ලොකුවට පෙනෙනවාද?', // TODO native speaker review
  'quiz.q3': 'ඔබට කළු ලප සහ අධික තෙල් සහිත බවක් තිබෙනවාද?', // TODO native speaker review
  'quiz.q4': 'ඔබේ හිසකෙස් ඉක්මනින් තෙල් සහිත වෙනවාද?', // TODO native speaker review
  'quiz.q5': 'ඔබේ කම්මුල් සහ නිකට (U-කලාපය) වියළි බවක් දැනෙනවාද?', // TODO native speaker review
  'quiz.q6': 'මුහුණ සේදීමෙන් පසු ඔබේ සම තද වූ බවක් දැනෙනවාද?', // TODO native speaker review
  'quiz.q7': 'ඔබේ නළල සහ නාසය (T-කලාපය) තෙල් සහිත වෙනවාද?', // TODO native speaker review
  'quiz.q8': 'ඔබේ සමේ බොහෝ විට පොතු ගැලවී යනවාද?', // TODO native speaker review
  'quiz.q9': 'ඔබේ සම සාමාන්‍යයෙන් වියළි හා තද බවක් දැනෙනවාද?', // TODO native speaker review
  'quizConcernTitle': 'ඔබේ ප්‍රධාන සමේ ගැටලුව කුමක්ද?', // TODO native speaker review
  'quizConcernSubtitle': 'ඔබට වඩාත්ම බලපාන එක් සමේ ගැටලුවක් තෝරන්න', // TODO native speaker review
  'quiz.concern.sensitive': 'සංවේදී', // TODO native speaker review
  'quiz.concern.sensitive.s1': 'පහසුවෙන්ම රතු වීමට පත් වේ', // TODO native speaker review
  'quiz.concern.sensitive.s2': 'නිතරම සමේ ප්‍රතික්‍රියා සහ ගැටලු ඇති වේ', // TODO native speaker review
  'quiz.concern.uneven': 'අසමාන', // TODO native speaker review
  'quiz.concern.uneven.s1': 'අඳුරු ලප සහ වර්ණක සහිත සම', // TODO native speaker review
  'quiz.concern.uneven.s2': 'අඳුරු සහ අසමාන සමේ පැහැය', // TODO native speaker review
  'quiz.concern.wrinkled': 'රැළි වැටුණු', // TODO native speaker review
  'quiz.concern.wrinkled.s1': 'සමේ ඇදෙනසුලු බව අඩුවීම', // TODO native speaker review
  'quiz.concern.wrinkled.s2': 'පැහැදිලි රැළි සහ සිහින් ඉරි ඇත', // TODO native speaker review
  'quizResultTitle': 'ඔබේ සමේ වර්ගය...', // TODO native speaker review
  'quizResultDisclaimer': 'මෙය ඔබගේ පිළිතුරු මත පදනම් වූ යෝජනාවකි. ඔබට එය වෙනස් කළ හැක.', // TODO native speaker review
  'continue': 'ඉදිරියට යන්න', // TODO native speaker review
  'chooseDifferentSkin': 'වෙනත් සමේ වර්ගයක් තෝරන්න', // TODO native speaker review
  'idleWarningTitle': 'ඔබ තවමත් මෙහි සිටිනවාද?', // TODO native speaker review
  'idleWarningBody': 'ඔබගේ තේරීම් තත්පර {n}කින් ඉවත් කෙරේ.', // TODO native speaker review
  'idleWarningStay': 'මම තවමත් මෙහි සිටිමි', // TODO native speaker review
};
