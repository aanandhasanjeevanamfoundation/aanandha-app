/// Contact address used by the Contact Us screen.
/// NOTE: replace with the foundation's real support email.
const supportEmail = 'support@example.com';

const appVersion = '1.6.0';

class Faq {
  const Faq(this.question, this.answer);

  final String question, answer;
}

const faqs = <Faq>[
  Faq(
    'How do I log in?',
    'Enter your mobile number on the Login screen and tap Send OTP. Enter the '
        'code you receive to continue. New members can tap Register first.',
  ),
  Faq(
    'How do I join a live Zoom session?',
    'Open Live Zoom Sessions from the Home screen or the menu, and tap Join '
        'Session on an upcoming session.',
  ),
  Faq(
    'Where can I see upcoming programs and events?',
    'Open Calendar / Events from the menu or the Daily Calendar card on Home. '
        'Tap a date to see what is planned on that day.',
  ),
  Faq(
    'How do I change my name, photo or email?',
    'Go to Settings, then Edit Profile. Tap the photo to change it and press '
        'Save Changes when you are done.',
  ),
  Faq(
    'How do I change my phone number?',
    'Go to Settings, then Phone Number. Enter the new number and verify it '
        'with the OTP.',
  ),
  Faq(
    'What is Premium content?',
    'Premium gives members access to live and recorded video and audio '
        'sessions. Tap Premium Session on Home to learn more.',
  ),
  Faq(
    'How do I stop notifications?',
    'Go to Settings, then Notifications, and switch off the reminders you do '
        'not want.',
  ),
];

/// Draft text. NOTE: replace with the foundation's official policy.
const privacyPolicyText = '''
Aanandha Sanjeevanam Foundation respects your privacy.

Information we keep
Your name, mobile number, email, date of birth, gender, district and profile photo, which you give us when you register or edit your profile.

How we use it
To identify you as a member, to show your sessions and events, and to send reminders you have turned on.

Your choices
You can edit your details or turn notifications off in Settings at any time. You can delete your account from Settings, which removes your details from this device.

Contact
For any privacy question, use Contact Us in Settings.
''';

/// Draft text. NOTE: replace with the foundation's official terms.
const termsText = '''
By using the Aanandha Sanjeevanam app you agree to these terms.

Use of the app
The app offers articles, guided sessions and events for wellbeing. It is not medical advice. Please consult a doctor for any health condition.

Your account
Keep your mobile number and OTP private. You are responsible for activity on your account.

Content
Articles, audio and video belong to Aanandha Sanjeevanam Foundation and are for personal use only. Please do not copy or share premium content.

Changes
We may update these terms from time to time. Continuing to use the app means you accept the updated terms.
''';
