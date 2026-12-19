// Single source for the Privacy Policy and Terms of Service: shown in the app
// and turned into store PDFs by tool/make_legal.dart. Pure Dart on purpose.

const legalEffectiveDate = '19 December 2026';

/// Where users can reach the developer. Change before publishing if needed.
const legalContact =
    'Use the developer contact email shown on the Magma Core page in Google Play or the App Store.';

class LegalSection {
  const LegalSection(this.heading, this.paragraphs);
  final String heading;
  final List<String> paragraphs;
}

class LegalDoc {
  const LegalDoc(this.title, this.intro, this.sections);
  final String title;
  final String intro;
  final List<LegalSection> sections;
}

const privacyPolicy = LegalDoc(
  'Privacy Policy',
  'This Privacy Policy explains how Magma Core – Shape the Earth\'s Core ("the app", "we") handles information. '
      'In short: the app collects no personal data and works entirely offline.',
  [
    LegalSection('1. Information we collect', [
      'We do not collect, store on our servers, share or sell any personal information. '
          'The app has no registration, no login and no user profiles.',
      'The app does not access your location, contacts, camera, microphone, photos or any other personal data on your device.',
    ]),
    LegalSection('2. Data stored on your device', [
      'To keep your game going, the app saves the following only on your own device: completed levels, stars, best scores, '
          'collected crystals, and settings such as music volume, sound volume, mute, vibration, tips and reduced effects.',
      'This data never leaves your device. It is not sent to us or to anyone else, and the app turns off cloud backup of it. '
          'You can erase it at any time with Settings › Reset progress, or by uninstalling the app.',
    ]),
    LegalSection('3. No internet, advertising or tracking', [
      'The app does not use the internet. It contains no advertising, no analytics, no crash reporting services, '
          'no tracking and no advertising identifiers. It contains no third-party SDKs that collect user information.',
    ]),
    LegalSection('4. Purchases', [
      'The app is free to play and has no in-app purchases, subscriptions or paid features.',
    ]),
    LegalSection('5. Children', [
      'Because the app collects no personal information from anyone, it collects none from children. '
          'It is suitable for players of all ages.',
    ]),
    LegalSection('6. Permissions', [
      'The app requests no special device permissions.',
    ]),
    LegalSection('7. Changes to this policy', [
      'If this policy changes, the new version will be published with an updated effective date in the app and on its store pages.',
    ]),
    LegalSection('8. Contact', [legalContact]),
  ],
);

const termsOfService = LegalDoc(
  'Terms of Service',
  'These Terms of Service ("Terms") apply to your use of Magma Core – Shape the Earth\'s Core ("the app"). '
      'By installing or playing the app you agree to these Terms.',
  [
    LegalSection('1. Licence to use', [
      'We grant you a personal, non-exclusive, non-transferable, revocable licence to install and play the app on devices '
          'you own or control, for your own non-commercial entertainment.',
    ]),
    LegalSection('2. Free app', [
      'The app is free. It has no in-app purchases, subscriptions, paid features or advertising.',
    ]),
    LegalSection('3. Acceptable use', [
      'You agree not to copy, modify, resell, redistribute, reverse engineer or create derivative works from the app, '
          'except where the law allows this regardless of these Terms.',
    ]),
    LegalSection('4. Ownership', [
      'The app, its levels, artwork, music, sound effects, name and logo are owned by the developer and protected by '
          'intellectual-property laws. Open-source components are used under their own licences, listed in Credits › Licenses.',
    ]),
    LegalSection('5. Your progress', [
      'Game progress is stored only on your device. Uninstalling the app, clearing its data or using Reset progress '
          'deletes it permanently, and we cannot restore it.',
    ]),
    LegalSection('6. Disclaimer', [
      'The app is provided "as is" and "as available", without warranties of any kind, to the fullest extent permitted by law. '
          'We do not guarantee that it will be error-free or uninterrupted.',
    ]),
    LegalSection('7. Limitation of liability', [
      'To the fullest extent permitted by law, the developer is not liable for any indirect, incidental or consequential damages '
          'arising from your use of the app. Nothing in these Terms limits rights you have under consumer law that cannot be excluded.',
    ]),
    LegalSection('8. App stores', [
      'If you downloaded the app from the Apple App Store or Google Play, their terms also apply. Apple and Google are not '
          'responsible for the app or its support.',
    ]),
    LegalSection('9. Changes', [
      'We may update these Terms. The current version, with its effective date, is always available inside the app.',
    ]),
    LegalSection('10. Contact', [legalContact]),
  ],
);
