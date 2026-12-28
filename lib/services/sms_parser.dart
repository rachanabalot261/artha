import '../core/models/transaction_model.dart';
import 'merchant_category.dart';

/// Finds the payment in a message from a bank or a payment app.
///
/// Every bank words its messages differently, and changes them from time to
/// time. So there is no pattern per bank. Instead the parser works in steps:
///
///  1. Messages that only talk about money are dropped: codes, offers, failed
///     payments, receipts.
///  2. Among all payment words ("debited", "received") and all amounts, the
///     pair that stands closest together counts. "debited for Rs 450; SWIGGY
///     credited" is a debit of 450, because "debited" is nearer to the amount.
///  3. Name, date, account digits and reference number are read from the rest.
///
/// This file and what it imports are plain Dart without Flutter or plugins.
class SmsParser {
  /// Returns the payment, or null if the message doesn't report one.
  static TransactionModel? parse(String body, DateTime receivedAt,
      {String sender = ''}) {
    if (whyIgnored(body, sender: sender) != null) return null;

    final text = _tidyText(body);
    final (:isDebit, :amount) = _findPayment(text)!;
    // From "Not you?" on there is only advice, with phone numbers in it.
    final facts = text.split(_advice).first;
    final name = _findName(facts, isDebit);

    return TransactionModel(
      merchant: name,
      amount: amount,
      category:
          isDebit || _refund.hasMatch(facts) ? categoryOf(name) : 'Income',
      type: isDebit ? 'debit' : 'credit',
      date: _findDate(facts, receivedAt),
      source: 'sms',
      rawSms: body,
      account: _findAccount(facts),
      upiRef: _reference.firstMatch(facts)?.group(1),
    );
  }

  /// The reason why a message is not taken as a payment, or null if it is one.
  static String? whyIgnored(String body, {String sender = ''}) {
    // Banks write under a name ("VM-HDFCBK-S"). A payment message from a phone
    // number is a friend's text or a well-known fraud. "-P" marks advertising.
    if (sender.isNotEmpty && !sender.contains(RegExp('[A-Za-z]'))) {
      return 'phone number';
    }
    if (sender.toUpperCase().endsWith('-P')) return 'offer';

    final text = _tidyText(body);
    for (final MapEntry(key: reason, value: pattern) in _notPayments.entries) {
      if (!pattern.hasMatch(text)) continue;
      // "failed, Rs 450 has been reversed": this money did come back.
      if (reason == 'failed' && _done(_cameBack, text).isNotEmpty) continue;
      // Some banks print an offer below a real payment.
      if (reason == 'offer' && _reference.hasMatch(text)) continue;
      return reason;
    }
    if (!_ownMoney.hasMatch(text)) return 'no account named';
    if (_findPayment(text) == null) return 'nothing paid';
    return null;
  }

  // ─── STEP 1: messages that only talk about money ──────────────

  static final Map<String, RegExp> _notPayments = {
    // "482913 is your OTP", but not "Never share OTP/PIN" below a real payment
    'code': _re(r'\b\d{4,8} is (?:\w+ ){0,3}(?:otp|one[- ]time|password|code)'
        r'|\b(?:otp|password|code)\b.{0,90}?\bis:? ?\d{4,8}\b'
        r'|\botp:? ?\d{4,8}\b'),
    'failed': _re(r'\b(?:has|was|is|txn|transaction|payment|\*\d{4}) failed\b'
        r'|\bfailed (?:due|because|at|for|as)\b'
        r'|\b(?:declined|unsuccessful|rejected|bounced|not successful)\b'
        r'|\b(?:could not|cannot|couldn.t) be (?:processed|completed)\b'),
    'reminder': _re(r'\breminder\b|\bscheduled\b|\bis due\b'),
    'request': _re(r'\brequest(?:ed|s)?\b.{0,20}(?:money|payment|\brs|inr|₹)'
        r'|\bpayment request\b'),
    'offer': _re(r'\b(?:pre-?approved|personal loan|apply now|offers?|lakhs?'
        r'|vouchers?|coupons?|congratulations|cashback on)\b'
        r'|\b(?:convert|won|win) (?:rs|inr|₹)'
        r'|\bget (?:flat|up ?to|rs|inr|₹|cr|\d+ ?%)'),
    'mandate': _re(r'\bsuccessfully (?:created|registered|activated|set ?up'
        r'|cancelled|revoked|modified)\b'
        r'|\b(?:created|registered|activated|set ?up|cancelled|revoked'
        r'|modified) successfully\b'
        r'|\breceived (?:today )?for processing\b'),
    // A shop or a card company thanks for money that the bank reports as well
    'receipt': _re(r'\bpayment of .{0,45}(?:received|credited)\b.{0,40}card\b'
        r'|\breceived (?:a |your |the )?payment\b|\breceived as payment\b'
        r'|\bcredited to (?:the )?beneficiary\b'
        r'|\bhas received .{0,30}\bfrom your\b'
        r'|\binterest .{0,30}\bpaid on your\b'),
  };

  /// A payment message names the account, card or wallet that was used, or at
  /// least its last digits ("XX1234").
  static final _ownMoney = _re(r'a/c|\bacc?\b|acct|account|card|wallet|\bupi\b'
      r'|\bbal(?:ance)?\b|\batm\b|netbanking|\b[x*]+\d{3,4}\b');

  // ─── STEP 2: direction and amount ─────────────────────────────

  // Not \b in front: "Rs.9999credited" has no space
  static final _creditWords = _re(r'(?<![a-z])(?:credited|received|deposited'
      r'|refunded|reversed|cr|(?:sent|transferred) to your)(?![a-z])');
  static final _debitWords =
      _re(r'(?<![a-z])(?:debited|spent|sent(?! to your)|paid'
          r'|withdrawn|deducted|transferred(?! to your)|dr|was made|done at'
          r'|payment successful|processed successfully|(?:is|was) successful)'
          r'(?![a-z])');
  static final _cameBack = _re(r'\b(?:reversed|refunded|credited back)\b');
  static final _refund = _re(r'\b(?:refund|refunded|reversed|cashback)\b');

  /// "will be debited", "to be credited", "if paid": nothing has happened yet.
  static final _notYet =
      _re(r'\b(?:(?:will|would|shall|may|can|cannot|could|to)'
          r'(?: \w+)? (?:be|get)(?: auto)?|if|once|when|not|already)[\s-]*$');

  /// "Rs.450.00", "INR 1,23,456.78", "₹99", and SBI's "debited by 450.0"
  static final _amount =
      _re(r'(?:\brs|\binr|₹|(?<=\b(?:debited|credited) by ))[.:\s]*'
          r'((?:\d{1,3}(?:,\d{2,3})*,\d{3}|\d+)(?:\.\d{1,2})?)');

  /// What stands before an amount that is not the payment
  static final _balance =
      _re(r'(?:(?:\b|avl)bal(?:ance)?|limit|lmt|\bavl\w* amt)\b[^\d.]{0,20}$');

  static ({bool isDebit, double amount})? _findPayment(String text) {
    final words = [
      for (final m in _done(_debitWords, text)) (match: m, isDebit: true),
      for (final m in _done(_creditWords, text)) (match: m, isDebit: false),
    ];
    ({bool isDebit, double amount})? best;
    var shortest = 90; // further apart, word and amount have nothing in common

    for (final money in _amount.allMatches(text)) {
      if (_balance.hasMatch(text.substring(0, money.start))) continue;
      final amount = double.parse(money.group(1)!.replaceAll(',', ''));
      if (amount == 0) continue;
      for (final word in words) {
        final gap = word.match.start < money.start
            ? money.start - word.match.end
            : word.match.start - money.end;
        if (gap < shortest) {
          shortest = gap;
          best = (isDebit: word.isDebit, amount: amount);
        }
      }
    }
    return best;
  }

  /// The matches that report something as done, not as planned.
  static Iterable<RegExpMatch> _done(RegExp words, String text) => words
      .allMatches(text)
      .where((m) => !_notYet.hasMatch(text.substring(0, m.start)));

  // ─── STEP 3: name, date, account, reference ───────────────────

  static final _advice = _re(r'(?:if )?\bnot (?:you|u|done|withdrawn)\b'
      r'|\bto (?:block|dispute|report|manage|cancel)\b|\bsms block'
      r'|\bcall \d|\bfwd\b|\bforward\b');

  /// A name that begins after [start]. It ends at a word or a sign that never
  /// belongs to a name. The dot of an initial ("M. K. STORES") doesn't end it,
  /// nor does the first "on" in "at LIGHTS ON on 05-12-26".
  static RegExp _nameAfter(String start) => _re('$start(.+?)'
      r'(?=\s*(?:$|\n|[;,(/]|(?<!\b[a-z])\.(?!\w+@)'
      r'|\s(?:(?:ref|refno|upi|via|thru|using|from|for|has|is|avl|bal|rrn'
      r'|sihub)\b|in your|(?:on|at) (?:\d|your|date)'
      r'|\d{1,2}[-/]\d{1,2}[-/])))');

  /// Formats in which the name has a fixed place, with an example for each
  static final _fixedPlaces = [
    _re(r'/p2[am]/\d{12}/([^/\n]+)'), // UPI/P2M/634012345678/SWIGGY
    _nameAfter(r'upi-\d{12}-'), // at UPI-634012345678-BIRYANI HOUSE.
    _nameAfter('@upi_'), // @UPI_CHAI POINT 05-12-2026
    _nameAfter(r'by mb \d{10,12} '), // by MB 634012345678 SWIGGY, Bal
    _re(r'; (?:bal rs[. ]*[\d.,]+ )?(.+?) credited'), // ; SWIGGY credited.
    _re(r'neft cr-\w+-(.+?)-'), // NEFT Cr-CITI0000004-ACME SOFTWARE-
    _nameAfter(r'neft(?:inward)?[- ]\w+[-/]'), // NEFT-CITIN2633-ACME.
    // Info: ACH D- SUNRISE MUTUAL FUND-12345, InfoACH*LOAN EMI, Info- SHOP
    _re(r'info[:-]? ?(?:(?:n?ach|bil|inf)[*\s]+)?(?:d- ?)?(?:\d+\*)?'
        r'([a-z].+?)(?=[-*]\d|\.|$)'),
    _re(r'linked to mobile \w+\s*[-–]\s*(.+?)\s*\('), // mobile XXXX-ASHA K (
    _nameAfter('merchant: ?'), // Merchant: STREAMBOX SiHub
    _re(r'for (.+?) via e-?mandate'), // for Netflix via e-mandate ID
    _re(r'for (interest) paid'),
    _nameAfter(r'from account \w+/'), // from account XX9876/ASHA K (
    _re(r'\d\d:\d\d(?: ist)?\n(?!upi/|imps/)(.+)\navl'), // a line of its own
  ];

  /// "debited with Rs 3,000 & Acct XX456 credited"
  static final _otherAccount =
      _re(r'(?:&|and) (?:a/c|acct) [x*]*(\d{3,4}) (?:is )?credited');
  static final _cashOut = _re(r'withdrawn|cash ?wdl|\batm\b|\bcam\*');
  static final _cashIn = _re(r'\bcash\b.*\bdeposit|deposited in cash|\bcdm\b');

  /// "to VPA swiggy@icici"
  static final _address =
      _re(r'\b(?:to|from|by|at|towards|vpa) (?:vpa )?([\w.-]+)@[a-z]\w*');

  /// Otherwise the name stands behind one of these words, the surest first.
  static final _afterDebit =
      ['to', 'at', 'towards', 'on', 'for'].map(_behind).toList();
  static final _afterCredit = ['from', 'by'].map(_behind).toList();

  /// What follows [word], unless that is a date, an amount or the own account
  static RegExp _behind(String word) => _nameAfter('\\b$word\\b:?'
      r'(?!\s*(?:[\d₹]|(?:rs|inr|your|an?|a/c|account|upi|imps|neft|mob bk)\b))'
      r'[\s.+]*');

  static String _findName(String facts, bool isDebit) {
    if (isDebit && _cashOut.hasMatch(facts)) return 'ATM withdrawal';
    if (!isDebit && _cashIn.hasMatch(facts)) return 'Cash deposit';
    final account = _otherAccount.firstMatch(facts)?.group(1);
    if (account != null) return 'Account ••$account';
    for (final place in _fixedPlaces) {
      final name = place.firstMatch(facts)?.group(1);
      if (name != null) return _tidyName(name);
    }
    final address = _address.firstMatch(facts)?.group(1);
    if (address != null) return _nameFromAddress(address);

    for (final place in isDebit ? _afterDebit : _afterCredit) {
      final name = place.firstMatch(facts)?.group(1);
      if (name != null) return _tidyName(name);
    }
    return 'Unknown';
  }

  /// "asha.k" becomes "Asha K". Many addresses are somebody's phone number;
  /// only its last four digits are kept.
  static String _nameFromAddress(String address) {
    final a = address.toLowerCase();
    if (RegExp(r'^\d{10,12}$').hasMatch(a)) {
      return 'UPI ••${a.substring(a.length - 4)}';
    }
    if (a.startsWith('paytmqr')) return 'Paytm QR';
    if (RegExp(r'^(?:phonepeqr|q\d{6})').hasMatch(a)) return 'PhonePe QR';
    if (a.startsWith('bharatpe')) return 'BharatPe QR';
    if (a.startsWith('gpay-')) return 'Google Pay QR';
    final words = a.split(RegExp(r'[^a-z]+')).where((w) => w.isNotEmpty);
    // "indigo.paytm" is a payment to IndiGo that Paytm handles
    final own = words.where((w) =>
        !const {'paytm', 'rzp', 'razorpay', 'payu', 'phonepe'}.contains(w));
    return _tidyName((own.isEmpty ? words : own).join(' '));
  }

  static String _tidyName(String raw) {
    final words = raw
        .replaceAll(RegExp(r'^\W+|(?:[\s*-]+\d{3,})?[\s.,_*+-]*$'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) {
      if (w != w.toUpperCase() && w != w.toLowerCase()) return w; // McDonalds
      if (!RegExp('[aeiouy]', caseSensitive: false).hasMatch(w)) {
        return w.toUpperCase(); // KFC, BPCL
      }
      return w[0].toUpperCase() + w.substring(1).toLowerCase();
    });
    final name = words.join(' ');
    if (!name.contains(RegExp('[A-Za-z]'))) return 'Unknown';
    return name.length > 40 ? name.substring(0, 40).trim() : name;
  }

  /// "XX1234", "**1234", "...1234", "201***1234", "Card ending 1234"
  static final _accountDigits =
      _re(r'(?:(?<![a-z\d*])\d*[x*]+|(?<=a/c)[x*]*|\.{3}'
          r'|(?:card|account|a/c|acct)(?: no\.?)?(?: ending)?(?: with| in)? )'
          r'(\d{3,})(?![\d*])');

  /// Never more than the last four digits, even if the bank shows more.
  static String? _findAccount(String facts) {
    final digits = _accountDigits.firstMatch(facts)?.group(1);
    if (digits == null) return null;
    return digits.length > 4 ? digits.substring(digits.length - 4) : digits;
  }

  /// The 12-digit number that UPI and IMPS give to each payment
  static final _reference = _re(
      r'(?:ref|rrn|upi|imps|utr|txn|\bmb)[^\d\n]{0,12}(?:p2[am]/)?(\d{12})(?!\d)');

  static const _months = 'jan feb mar apr may jun jul aug sep oct nov dec';
  static const _time =
      r'(?:[\s,:]+(?:at )?(\d{1,2}):(\d\d)(?::\d\d)?(?: ?([ap])m)?)?';
  static final _yearFirst = _re(r'\b(\d{4})[-:/](\d\d)[-:/](\d\d)' '$_time');
  static final _dayFirst = _re(r'(?<![\d.])(\d{1,2})[-/ ]?'
      '(\\d{1,2}(?=[-/])|${_months.replaceAll(' ', '|')})'
      r'[-/ ]?(\d{4}|\d\d)(?!\d)'
      '$_time');

  /// The date in the text if it makes sense, otherwise the time of arrival.
  static DateTime _findDate(String facts, DateTime receivedAt) {
    final found = [
      for (final m in _yearFirst.allMatches(facts))
        _date(m, year: m[1]!, month: m[2]!, day: m[3]!),
      for (final m in _dayFirst.allMatches(facts))
        _date(m, year: m[3]!, month: m[2]!, day: m[1]!),
    ].nonNulls;

    for (final (:date, :hasTime) in found) {
      final age = receivedAt.difference(date).inDays;
      if (age < -1 || age > 60) continue;
      final sameDay = date.day == receivedAt.day && age.abs() <= 1;
      return hasTime || !sameDay ? date : receivedAt;
    }
    return receivedAt;
  }

  static ({DateTime date, bool hasTime})? _date(RegExpMatch m,
      {required String year, required String month, required String day}) {
    final y = int.parse(year) + (year.length == 2 ? 2000 : 0);
    final mo = int.tryParse(month) ??
        _months.split(' ').indexOf(month.toLowerCase()) + 1;
    final d = int.parse(day);
    var hour = int.tryParse(m[4] ?? '') ?? 0;
    final half = m[6]?.toLowerCase();
    if (half == 'p' && hour < 12) hour += 12;
    if (half == 'a' && hour == 12) hour = 0;
    final date = DateTime(y, mo, d, hour, int.tryParse(m[5] ?? '') ?? 0);
    // DateTime turns the 45th of a month into some other day: not a date then
    if (date.month != mo || date.day != d) return null;
    return (date: date, hasTime: m[4] != null);
  }

  // ─── HELPERS ──────────────────────────────────────────────────

  static RegExp _re(String pattern) => RegExp(pattern, caseSensitive: false);

  /// One kind of space, one kind of line break, and plain letters: SBI Card
  /// writes "𝗌𝗉𝖾𝗇𝗍" with mathematical signs that only look like letters.
  static String _tidyText(String body) {
    const firstSign = 0x1D400, lastSign = 0x1D6A3; // 13 alphabets of A-Z, a-z
    final plain = String.fromCharCodes(body.runes.map((c) {
      if (c < firstSign || c > lastSign) return c;
      final i = (c - firstSign) % 52;
      return i < 26 ? 0x41 + i : 0x61 + i - 26;
    }));
    return plain
        .replaceAll(RegExp(r'[^\S\n]+'), ' ')
        .replaceAll(RegExp(r' ?\n\s*'), '\n')
        .trim();
  }
}
