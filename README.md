# Artha

[![CI](https://github.com/rachanabalot261/artha/actions/workflows/ci.yml/badge.svg)](https://github.com/rachanabalot261/artha/actions/workflows/ci.yml)

An Android app that finds the payments in your bank's SMS, keeps them in an
encrypted database on the phone, and answers questions about them with a
language model on your own laptop.

<p>
  <img src="docs/dashboard.png" width="260" alt="Dashboard: income, spending and saving of a month, spending by category, six months as a chart">
  <img src="docs/transactions.png" width="260" alt="List of payments with name, category, date and amount">
  <img src="docs/chat_notice.png" width="260" alt="Notice before the first question: what is sent to the laptop, and that the connection is not encrypted">
</p>

These are the real screens with invented payments, drawn by
`flutter test --update-goldens test/pictures_test.dart`.

## What it does

- **Import from SMS.** When you tap the button, Artha looks through the bank
  messages of the last 12 months. It takes the amount, direction, name, date,
  account digits and UPI reference. It skips codes, offers, reminders and failed
  payments.
- **Duplicates.** The bank and the payment app often both write about one payment.
  The UPI reference number shows that they mean the same one, so it counts once.
- **Dashboard.** Income, spending and saving of a month, categories, and a chart
  of six months.
- **Chat.** Your question goes to [Ollama](https://ollama.com) on your laptop,
  together with a short summary of your payments. It is off until you agree.
- **Lock.** Artha opens with the fingerprint, face or PIN of the phone and locks
  itself after 30 seconds in the background.
- You can also add, correct, search and delete payments by hand.

## What is sent where

| Data | Where it goes |
|---|---|
| Messages | Read on the phone, only when you tap "Import from SMS", never sent. Messages from phone numbers are left out, only senders with a name count. |
| Payments | The encrypted database on the phone. It is not part of Android's backup. |
| Chat | Your question, this month's totals and categories, the totals of six months, and at most 12 payments of the last 7 days (date, name, amount, category) go to the laptop. |
| Anything else | Nothing. There is no account, no server and no tracking. |

The connection to the laptop is **plain HTTP**. Others in the same WiFi could
read along, so use it only at home. Artha accepts only private addresses such as
`192.168.1.20`, never one in the internet. The notice before the first question
says all this and can show the exact text that would be sent.

## Encryption

1. On the first start, `key_manager.dart` makes a random password of 32
   characters.
2. SQLCipher encrypts the whole database file with it (AES-256).
3. The password is stored encrypted as well. The key for that is made in the
   Android Keystore and can't be copied out of it.
4. If there is a database but its password can't be read, Artha says so and
   changes nothing. A new password would make the old payments unreadable.

## Run it

**Ready-made:** open the newest run under
[Actions](https://github.com/rachanabalot261/artha/actions) and download
`artha-apk` (needs a GitHub login). It is signed with a debug key that is new in
each run, so an older version has to be removed first, and its data goes with it.

**From the source,** with Flutter 3.41.9, Java 17, the Android SDK and a connected
phone with Android 7 or newer:

```bash
git clone https://github.com/rachanabalot261/artha.git
cd artha
flutter pub get
flutter run
```

**If Android refuses the SMS permission** (Android 15 does that for apps that
don't come from a store): Settings > Apps > Artha > three dots > "Allow
restricted settings". Then import again.

**For the chat,** once on the laptop:

```bash
ollama pull phi3:mini
OLLAMA_HOST=0.0.0.0 ollama serve            # Linux, macOS
$env:OLLAMA_HOST="0.0.0.0"; ollama serve    # Windows PowerShell
```

Every device in the network can use Ollama then, so stop it when you are done.
Type the address of the laptop into the notice in the Chat tab.

## How it works

```mermaid
flowchart LR
  subgraph phone [Phone]
    inbox[SMS inbox] -->|MainActivity.kt| parser[sms_parser.dart]
    parser --> db[(database_helper.dart<br>SQLCipher)]
    keystore[Android Keystore] -.->|key_manager.dart| db
    db --> screens[Dashboard and list]
    db --> prompt[prompt_builder.dart]
  end
  prompt -->|ai_services.dart<br>only with consent| ollama[Ollama on the laptop]
```

- **Parser.** Each bank words its messages differently, so there is no pattern per
  bank. Among all payment words ("debited", "received") and all amounts, the pair
  that stands closest together counts. Balances and "will be debited" are left
  out before that.
- **Same payment?** `insertNew` in `database_helper.dart` compares the reference
  number. If only one of two messages has one, then direction, amount, account and
  time (5 minutes) have to agree.
- **Own accounts.** Paid and received under the same reference becomes a
  "Transfer", which counts neither as spending nor as income.
- **State.** Riverpod providers in `lib/core/providers` connect the screens in
  `lib/features` with the services.

## Tests

```bash
flutter test       # needs no phone, network or keys
flutter analyze
```

- `sms_parser_test.dart`: 91 payment messages in the style of Indian banks and UPI
  apps (count them with `flutter test --name "is a payment"`), and 43 messages
  that must be ignored (`--name "is ignored"`). All of them are invented.
- `database_test.dart`: duplicates, totals by category and month, deleting.
- `chat_context_test.dart`, `ai_service_test.dart`: exactly what is sent. Without
  consent nothing is sent, and the database isn't even read.
- `screens/`: the four tabs and the lock, also on a small phone with large letters.

## Limits

- Only for Android, because iOS doesn't let apps read SMS.
- The parser was written against the messages in `test/helpers/messages.dart`. A
  bank that words its texts differently can be missed or read wrongly. Payments in
  foreign currency are skipped.
- Two messages about one payment count twice if both lack the reference number.
- The lock is a check inside the app. The key in the Keystore isn't tied to the
  fingerprint, and a phone without a screen lock opens Artha without asking.
- A deleted payment from an SMS stays in the database, hidden, so that the next
  import doesn't bring it back.
- The tests use plain SQLite and stand-ins for the inbox and the fingerprint.
  SQLCipher, the Keystore and both of these need a real phone.
- Phi-3 Mini is a small model and can be wrong. The dashboard doesn't use it.

## How it was made

The first version is from May 2026 and still in the git history. In December 2026 the SMS
import, the duplicate check, the consent for the chat and all tests were added with an
AI assistant (Claude) as pair programmer.

## Licence

MIT, see [LICENSE](LICENSE). The pictures use Roboto and Material Icons (Apache
2.0) and Noto Color Emoji (SIL Open Font License, see `test/fonts/OFL.txt`).
