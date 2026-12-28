/// Invented messages in the wording that Indian banks and payment apps use.
///
/// Nothing in here is real: no account, reference, person or address. The phone
/// numbers start with 555 or are all zeros, which no Indian number does.
library;

/// When all these messages arrived
final receivedAt = DateTime(2026, 12, 5, 20);

/// A message that reports a payment, with everything the parser has to find.
class Payment {
  final String format, sender, body;
  final String type;
  final double amount;
  final String name;
  final String? account, ref;
  final String category;

  /// The time in the message. Without one, the time of arrival counts.
  final DateTime? time;

  const Payment(this.format, this.sender, this.body,
      {this.type = 'debit',
      required this.amount,
      required this.name,
      this.account,
      this.ref,
      required this.category,
      this.time});
}

/// A message that must not become a payment, and the reason for it.
class NoPayment {
  final String format, sender, body, reason;
  const NoPayment(this.format, this.sender, this.body, this.reason);
}

DateTime _at(int hour, int minute) => DateTime(2026, 12, 5, hour, minute);

final payments = <Payment>[
  // ─── HDFC Bank ─────────────────────────────────────────────────
  const Payment(
      'HDFC UPI, one line per field',
      'VM-HDFCBK-S',
      'Sent Rs.450.00\nFrom HDFC Bank A/C *1234\nTo SWIGGY\nOn 05/12/26\n'
          'Ref 634000000001\nNot You?\nCall 18000000000/SMS BLOCK UPI to 5550000000',
      amount: 450,
      name: 'Swiggy',
      account: '1234',
      ref: '634000000001',
      category: 'Food'),
  const Payment(
      'HDFC UPI, all in one line',
      'AD-HDFCBK-S',
      'Sent Rs.1,250.50 From HDFC Bank A/C *1234 To GREEN GROCER PVT LTD On 05/12/26 '
          'Ref 634000000002 Not You? Call 18000000000/SMS BLOCK UPI to 5550000000',
      amount: 1250.50,
      name: 'Green Grocer PVT LTD',
      account: '1234',
      ref: '634000000002',
      category: 'Food'),
  const Payment(
      'HDFC UPI to an address',
      'VK-HDFCBK',
      'HDFC Bank: Rs 60.00 debited from a/c **1234 on 05-12-26 to VPA '
          'city.metro@icici(UPI Ref No 634000000003). Not you? Call on 18000000000 to report',
      amount: 60,
      name: 'City Metro',
      account: '1234',
      ref: '634000000003',
      category: 'Transport'),
  Payment(
      'HDFC card',
      'VM-HDFCBK-S',
      'Spent Rs.1299 On HDFC Bank Card 5678 At AMAZON PAY INDIA On 2026-12-05:18:22:10.'
          'Not You? To Block+Reissue Call 18000000000/SMS BLOCK CC 5678 to 5550000000',
      amount: 1299,
      name: 'Amazon Pay India',
      account: '5678',
      category: 'Shopping',
      time: _at(18, 22)),
  Payment(
      'HDFC card, name cut off',
      'VM-HDFCBK-S',
      'Spent Rs.389.00 On HDFC Bank Card 5678 At ..BLUE DOOR CAFE HOU_ On '
          '2026-12-05:09:15:44.Not You? To Block+Reissue Call 18000000000',
      amount: 389,
      name: 'Blue Door Cafe Hou',
      account: '5678',
      category: 'Food',
      time: _at(9, 15)),
  Payment(
      'HDFC cash machine',
      'VM-HDFCBK-S',
      'Withdrawn Rs.2000 From HDFC Bank Card x5678 At +MARKET ROAD On '
          '2026-12-05:10:11:12 Bal Rs.12345.67 Not You? Call 18000000000',
      amount: 2000,
      name: 'ATM withdrawal',
      account: '5678',
      category: 'Other',
      time: _at(10, 11)),
  const Payment(
      'HDFC standing order',
      'JD-HDFCBK-S',
      'UPDATE: INR 5,000.00 debited from HDFC Bank XX1234 on 05-DEC-26. Info: ACH D- '
          'SUNRISE MUTUAL FUND-1234567890. Avl bal:INR 23,456.78',
      amount: 5000,
      name: 'Sunrise Mutual Fund',
      account: '1234',
      category: 'Other'),
  const Payment(
      'HDFC net banking',
      'VM-HDFCBK-S',
      'Payment Successful! Rs. 2500.00 from A/c ****1234 to ACME INSURANCE via HDFC '
          'Bank NetBanking. Not you?Call 18000000000',
      amount: 2500,
      name: 'Acme Insurance',
      account: '1234',
      category: 'Other'),
  Payment(
      'HDFC credit card through UPI',
      'VM-HDFCBK-S',
      'A transaction of Rs. 320.00 was made using your HDFC Bank Pixel Play Credit Card '
          'at chai.point@axis via UPI 634000000004 on 05/12/26 at 17:05. Not you? Block '
          'your Card: https://example.invalid/b or SMS BLOCKPCC 5678 to 5550000000',
      amount: 320,
      name: 'Chai Point',
      ref: '634000000004',
      category: 'Food',
      time: _at(17, 5)),
  const Payment(
      'HDFC UPI received',
      'VM-HDFCBK-S',
      'Credit Alert!\nRs.2000.00 credited to HDFC Bank A/c XX1234 on 05-12-26 from VPA '
          'asha.demo@okhdfcbank (UPI 634000000028)',
      type: 'credit',
      amount: 2000,
      name: 'Asha Demo',
      account: '1234',
      ref: '634000000028',
      category: 'Income'),
  const Payment(
      'HDFC UPI received, older wording',
      'VK-HDFCBK',
      'HDFC Bank: Rs. 2000.00 credited to a/c XXXXXX1234 on 05-12-26 by a/c linked to '
          'VPA rahul.demo7@okaxis (UPI Ref No 634000000029).',
      type: 'credit',
      amount: 2000,
      name: 'Rahul Demo',
      account: '1234',
      ref: '634000000029',
      category: 'Income'),
  Payment(
      'HDFC salary, reported days later',
      'VM-HDFCBK-S',
      'Update! INR 65,000.00 deposited in HDFC Bank A/c XX1234 on 30-NOV-26 for NEFT '
          'Cr-CITI0000004-ACME SOFTWARE PVT LTD-A EXAMPLE-CITIN00000000001.Avl bal INR '
          '1,23,456.78. Cheque deposits in A/C are subject to clearing',
      type: 'credit',
      amount: 65000,
      name: 'Acme Software PVT LTD',
      account: '1234',
      category: 'Income',
      time: DateTime(2026, 11, 30)),
  const Payment(
      'HDFC interest',
      'VM-HDFCBK-S',
      'Update! INR 1,234.00 deposited in HDFC Bank A/c XX1234 on 05-DEC-26 for Interest '
          'paid till 30-NOV-2026.Avl bal INR 24,690.78. Cheque deposits in A/C are '
          'subject to clearing',
      type: 'credit',
      amount: 1234,
      name: 'Interest',
      account: '1234',
      category: 'Income'),
  Payment(
      'HDFC card payment taken back',
      'VM-HDFCBK-S',
      'Transaction Reversed!On HDFC Bank CREDIT Card xx5678 Amt: Rs.1299.00 By AMAZON '
          'On 2026-12-05:18:22:10',
      type: 'credit',
      amount: 1299,
      name: 'Amazon',
      account: '5678',
      category: 'Shopping',
      time: _at(18, 22)),
  const Payment(
      'HDFC UPI failed, money came back',
      'VM-HDFCBK-S',
      'Your UPI txn of Rs.450.00 to swiggy@icici failed. Rs.450.00 has been reversed to '
          'A/c XX1234. UPI Ref 634000000001 -HDFC Bank',
      type: 'credit',
      amount: 450,
      name: 'Swiggy',
      account: '1234',
      ref: '634000000001',
      category: 'Food'),

  Payment(
      'HDFC card, shop with "on" in its name',
      'VM-HDFCBK-S',
      'Spent Rs.572.25 On HDFC Bank Card 5678 At LIGHTS ON On 2026-12-05:08:26:20.Not You? '
          'To Block+Reissue Call 18000000000',
      amount: 572.25,
      name: 'Lights On',
      account: '5678',
      category: 'Other',
      time: _at(8, 26)),

  // ─── State Bank of India ───────────────────────────────────────
  const Payment(
      'SBI UPI, amount without a currency',
      'BZ-SBIUPI-S',
      'Dear UPI user A/C X1234 debited by 450.0 on date 05Dec26 trf to SWIGGY Refno '
          '634000000005. If not u? call 18000000000. -SBI',
      amount: 450,
      name: 'Swiggy',
      account: '1234',
      ref: '634000000005',
      category: 'Food'),
  const Payment(
      'SBI IMPS',
      'JD-SBIINB-S',
      'Dear SBI User, your A/c X1234-debited by Rs.500.00 on 05Dec26 transfer to RAHUL S '
          'Ref No 634000000006. If not done by you, fwd this SMS to 5550000000/Call '
          '18000000000 to block UPI - SBI',
      amount: 500,
      name: 'Rahul S',
      account: '1234',
      ref: '634000000006',
      category: 'Other'),
  Payment(
      'SBI debit card',
      'VM-ATMSBI-S',
      'Dear Customer, transaction number 5678 for Rs.799.00 by SBI Debit Card 4321 done '
          'at SUNNY TRENDS on 05Dec26 at 17:45:12. Your updated available balance is '
          'Rs.12345.67. If not done by you, forward this SMS to 5550000000/ call '
          '18000000000 to block card.',
      amount: 799,
      name: 'Sunny Trends',
      account: '4321',
      category: 'Other',
      time: _at(17, 45)),
  const Payment(
      'SBI cash machine',
      'VM-ATMSBI-S',
      'Dear Customer, Rs.2000 withdrawn at SBI ATM S1BW000123 from A/cX1234 on 05Dec26 '
          'Transaction Number 5678. Available Balance Rs.12345.67. If not withdrawn by '
          'you, call 18000000000.',
      amount: 2000,
      name: 'ATM withdrawal',
      account: '1234',
      category: 'Other'),
  const Payment(
      'SBI Card',
      'JD-SBICRD-S',
      'Rs.1,299.00 spent on your SBI Credit Card ending 9876 at AMAZON on 05/12/26. '
          'Trxn. not done by you? Report at https://example.invalid/dispute',
      amount: 1299,
      name: 'Amazon',
      account: '9876',
      category: 'Shopping'),
  const Payment(
      'SBI Card, written with mathematical letters',
      'JD-SBICRD-S',
      'Rs.99.00 𝗌𝗉𝖾𝗇𝗍 𝗈𝗇 𝗒𝗈𝗎𝗋 𝖲𝖡𝖨 𝖢𝗋𝖾𝖽𝗂𝗍 𝖢𝖺𝗋𝖽 𝖾𝗇𝖽𝗂𝗇𝗀 9876 at CORNER BAKERY on 05/12/26. '
          '𝖳𝗋𝗑𝗇. 𝗇𝗈𝗍 𝖽𝗈𝗇𝖾 𝖻𝗒 𝗒𝗈𝗎? 𝖱𝖾𝗉𝗈𝗋𝗍 𝖺𝗍 https://example.invalid/dispute',
      amount: 99,
      name: 'Corner Bakery',
      account: '9876',
      category: 'Food'),
  Payment(
      'SBI Card, subscription charged',
      'JD-SBICRD-S',
      'Transaction Successful! Rs.1,999.00 has been debited to your SBI Credit Card '
          'XX9876 against recurring e-mandate registered by you at merchant site. '
          'Details: Merchant: STREAMBOX SiHub ID: AbCdEF1GhI Trxn. Ref. No.: '
          '12345678901234 Date: 05-Dec-2026. Time: 08:15:30',
      amount: 1999,
      name: 'Streambox',
      account: '9876',
      category: 'Other',
      time: receivedAt),
  const Payment(
      'SBI UPI received',
      'BZ-SBIUPI-S',
      'Dear SBI User, your A/c X1234-credited by Rs.2000 on 05Dec26 transfer from ASHA K '
          'Ref No 634000000030 -SBI',
      type: 'credit',
      amount: 2000,
      name: 'Asha K',
      account: '1234',
      ref: '634000000030',
      category: 'Income'),
  const Payment(
      'SBI IMPS received',
      'JD-SBIINB-S',
      'Dear Customer, Your a/c no. XXXXXXXX1234 is credited by Rs.2000.00 on 05-12-26 by '
          'a/c linked to mobile XXXXXXXXXX-RAHUL S (IMPS Ref no 634000000031).If not '
          'done by you, call 18000000000. -SBI',
      type: 'credit',
      amount: 2000,
      name: 'Rahul S',
      account: '1234',
      ref: '634000000031',
      category: 'Income'),

  const Payment(
      'SBI benefit from the government',
      'AD-CBSSBI-S',
      'Dear Customer, DBT/Govt. payment of Rs. 1,000.00 credited to your Acc No. '
          'XXXXX001234 on 05/12/26-SBI',
      type: 'credit',
      amount: 1000,
      name: 'Unknown',
      account: '1234',
      category: 'Income'),

  // ─── ICICI Bank ────────────────────────────────────────────────
  const Payment(
      'ICICI UPI, "debited" and "credited" in one message',
      'JM-ICICIT-S',
      'ICICI Bank Acct XX123 debited for Rs 450.00 on 05-Dec-26; SWIGGY credited. '
          'UPI:634000000007. Call 18000000 for dispute. SMS BLOCK 123 to 5550000000.',
      amount: 450,
      name: 'Swiggy',
      account: '123',
      ref: '634000000007',
      category: 'Food'),
  Payment(
      'ICICI UPI app',
      'JM-ICICIT-S',
      'ICICI Bank Savings Account XX123 is debited for Rs 80.00 on 05-Dec-26 at 13:22:45 '
          'for payment to CHAI STALL from UPI App. UPI Ref. No.: 634000000008. Call '
          '18000000 for dispute.',
      amount: 80,
      name: 'Chai Stall',
      account: '123',
      ref: '634000000008',
      category: 'Food',
      time: _at(13, 22)),
  const Payment(
      'ICICI card',
      'AX-ICICIT-S',
      'INR 1,899.00 spent using ICICI Bank Card XX6789 on 05-Dec-26 on SUNNY TRENDS. Avl '
          'Limit: INR 1,23,456.00. If not you, call 1800 0000/SMS BLOCK 6789 to 5550000000.',
      amount: 1899,
      name: 'Sunny Trends',
      account: '6789',
      category: 'Other'),
  const Payment(
      'ICICI loan instalment',
      'JM-ICICIT-S',
      'ICICI Bank Acc XX123 debited Rs. 4,999.00 on 05-Dec-26 InfoACH*LAPTOP LOAN EMI.Avl '
          'Bal Rs. 12,345.67.To dispute call 18000000 or SMS BLOCK 123 to 5550000000',
      amount: 4999,
      name: 'Laptop Loan Emi',
      account: '123',
      category: 'Other'),
  const Payment(
      'ICICI cash machine',
      'JM-ICICIT-S',
      'ICICI Bank Acc XX123 debited Rs. 5,000.00 on 05-Dec-26 NFS*CASH WDL*. Avb Bal Rs. '
          '12,345.67. To dispute Call 18000000 or SMS BLOCK 123 to 5550000000 .',
      amount: 5000,
      name: 'ATM withdrawal',
      account: '123',
      category: 'Other'),
  const Payment(
      'ICICI AutoPay, charged',
      'JM-ICICIT-S',
      'Your account has been debited with Rs 649.00 towards Netflix Entertainment Ser for '
          'AutoPay MERCHANTMANDATE. RRN 634000000009. Avl Bal Rs 12,345.67-ICICI Bank',
      amount: 649,
      name: 'Netflix Entertainment Ser',
      ref: '634000000009',
      category: 'Entertainment'),
  const Payment(
      'ICICI AutoPay, charged, with an offer below',
      'JM-ICICIT-S',
      'Your account has been debited with Rs 199.00 towards Spotify India for AutoPay '
          'MERCHANTMANDATE. RRN 634000000043. Get a Personal Loan up to Rs 5 lakh.',
      amount: 199,
      name: 'Spotify India',
      ref: '634000000043',
      category: 'Entertainment'),
  const Payment(
      'ICICI to another account',
      'JM-ICICIT-S',
      'ICICI Bank Acct XX123 debited with Rs 3,000.00 on 05-Dec-26 & Acct XX456 '
          'credited.IMPS:634000000010. Call 18000000 for dispute or SMS BLOCK 123 to '
          '5550000000',
      amount: 3000,
      name: 'Account ••456',
      account: '123',
      ref: '634000000010',
      category: 'Other'),
  const Payment(
      'ICICI UPI received',
      'JM-ICICIT-S',
      'Dear Customer, Acct XX123 is credited with Rs 2000.00 on 05-Dec-26 from ASHA K. '
          'UPI:634000000032-ICICI Bank.',
      type: 'credit',
      amount: 2000,
      name: 'Asha K',
      account: '123',
      ref: '634000000032',
      category: 'Income'),
  Payment(
      'ICICI UPI app received',
      'JM-ICICIT-S',
      'ICICI Bank Savings Account XX123 is credited with Rs 75.00 on 05-Dec-26 at '
          '18:12:01 for payment received from MEERA N via UPI App. UPI Ref. No.: '
          '634000000033.',
      type: 'credit',
      amount: 75,
      name: 'Meera N',
      account: '123',
      ref: '634000000033',
      category: 'Income',
      time: _at(18, 12)),
  Payment(
      'ICICI salary',
      'JM-ICICIT-S',
      'ICICI Bank Account XX123 credited:Rs. 65,000.00 on 30-Nov-26. Info '
          'NEFT-CITIN00000000002-ACME SOFTWARE. Available Balance is Rs. 98,765.43.',
      type: 'credit',
      amount: 65000,
      name: 'Acme Software',
      account: '123',
      category: 'Income',
      time: DateTime(2026, 11, 30)),

  const Payment(
      'ICICI dividend, name between numbers',
      'JM-ICICIT-S',
      'ICICI Bank Account XX123 credited:Rs. 104.00 on 05-Dec-26. Info INF*000100000002*ACME '
          'DIVIDEND*778. Available Balance is Rs. 98,869.43.',
      type: 'credit',
      amount: 104,
      name: 'Acme Dividend',
      account: '123',
      category: 'Income'),

  // ─── Axis Bank ─────────────────────────────────────────────────
  Payment(
      'Axis UPI to a shop',
      'AX-AXISBK-S',
      'INR 450.00 debited\nA/c no. XX1234\n05-12-26, 13:22:45\nUPI/P2M/634000000011/ZOMATO\n'
          'Not you? SMS BLOCKUPI Cust ID to 910000000000\nAxis Bank',
      amount: 450,
      name: 'Zomato',
      account: '1234',
      ref: '634000000011',
      category: 'Food',
      time: _at(13, 22)),
  Payment(
      'Axis UPI to a person',
      'AX-AXISBK-S',
      'INR 1500.00 debited\nA/c no. XX1234\n05-12-26, 08:05:10\nUPI/P2A/634000000012/MEERA N\n'
          'Not you? SMS BLOCKUPI Cust ID to 910000000000\nAxis Bank',
      amount: 1500,
      name: 'Meera N',
      account: '1234',
      ref: '634000000012',
      category: 'Other',
      time: _at(8, 5)),
  Payment(
      'Axis card, one line per field',
      'AX-AXISBK-S',
      'Spent INR 1299\nAxis Bank Card no. XX4321\n05-12-26 18:22:10 IST\nPET PLANET\n'
          'Avl Limit: INR 45678.9\nNot you? SMS BLOCK 4321 to 910000000000',
      amount: 1299,
      name: 'Pet Planet',
      account: '4321',
      category: 'Other',
      time: _at(18, 22)),
  Payment(
      'Axis card, all in one line',
      'AX-AXISBK-S',
      'Spent INR 640 using Axis Bank Credit Card no. XX4321 on 05-12-26 18:22:10 IST at '
          'BLINKIT. Avl limit: INR 45038.90. Not you? SMS BLOCK 4321 to +910000000000.',
      amount: 640,
      name: 'Blinkit',
      account: '4321',
      category: 'Food',
      time: _at(18, 22)),
  Payment(
      'Axis card, card number before the amount',
      'AX-AXISBK-S',
      'Spent\nCard no. XX4321\nINR 2350\n05-12-26 19:02:33\nAVENUE SUPE\nAvl Lmt INR '
          '42688.9\nSMS BLOCK 4321 to 910000000000, if not you - Axis Bank',
      amount: 2350,
      name: 'Avenue Supe',
      account: '4321',
      category: 'Food',
      time: _at(19, 2)),
  Payment(
      'Axis debit card',
      'AX-AXISBK-S',
      'INR 640.00 debited from A/c no. XX1234 on SUNNY TRENDS 05-12-2026 18:22:10 IST. '
          'Avl bal: INR 12345.67. Not you? SMS BLOCKCARD XX4321 to +910000000000 - Axis Bank',
      amount: 640,
      name: 'Sunny Trends',
      account: '1234',
      category: 'Other',
      time: _at(18, 22)),
  const Payment(
      'Axis AutoPay, charged',
      'AX-AXISBK-S',
      'Your A/c has been debited towards Google Play for INR 159.00 on 05-12-26. '
          '0a1b2c3d4e5f60718293a4b5c6d7e8f9@ptaxis - Axis Bank',
      amount: 159,
      name: 'Google Play',
      category: 'Subscriptions'),
  Payment(
      'Axis UPI received',
      'AX-AXISBK-S',
      'INR 2000.00 credited\nA/c no. XX1234\n05-12-26, 18:12:01 IST\n'
          'UPI/P2A/634000000034/ASHA K/HDFC BANK\nAxis Bank',
      type: 'credit',
      amount: 2000,
      name: 'Asha K',
      account: '1234',
      ref: '634000000034',
      category: 'Income',
      time: _at(18, 12)),
  Payment(
      'Axis IMPS received',
      'AX-AXISBK-S',
      'INR 5,000.00 credited to A/c no. XX1234 at 05-12-2026 18:12:01 IST\n'
          'Ref: IMPS/P2A/634000000035/RAHUL S/HDFC\n'
          'For any details, call 18000000000 - Axis Bank',
      type: 'credit',
      amount: 5000,
      name: 'Rahul S',
      account: '1234',
      ref: '634000000035',
      category: 'Income',
      time: _at(18, 12)),

  // ─── Kotak Mahindra Bank ───────────────────────────────────────
  const Payment(
      'Kotak UPI to a shop with a QR code',
      'VM-KOTAKB-S',
      'Sent Rs.85.00 from Kotak Bank AC X1234 to paytmqr281000000000x1y2z3@paytm on '
          '05-12-26.UPI Ref 634000000013. Not you, https://example.invalid/fraud',
      amount: 85,
      name: 'Paytm QR',
      account: '1234',
      ref: '634000000013',
      category: 'Other'),
  const Payment(
      'Kotak UPI to a phone number',
      'VM-KOTAKB-S',
      'Sent Rs.300.00 from Kotak Bank AC X1234 to 5550001234@ybl on 05-12-26.UPI Ref '
          '634000000014. Not you, https://example.invalid/fraud',
      amount: 300,
      name: 'UPI ••1234',
      account: '1234',
      ref: '634000000014',
      category: 'Other'),
  const Payment(
      'Kotak UPI, short',
      'JX-KOTAKD-S',
      'Sent Rs.90.00 from XXXXXX1234 to ASHA TEA STALL on 05/12/2026. UPI ref no. '
          '634000000015. Not you? Tap https://example.invalid/r to report -Kotak',
      amount: 90,
      name: 'Asha Tea Stall',
      account: '1234',
      ref: '634000000015',
      category: 'Food'),
  const Payment(
      'Kotak cash machine',
      'VM-KOTAKB-S',
      'Rs.3000.00 withdrawn via Kotak Debit Card XX5678 on 05/12/2026 at S1BN000123456. '
          'Avl Bal Rs.9345.67 Not you?Tap https://example.invalid/f',
      amount: 3000,
      name: 'ATM withdrawal',
      account: '5678',
      category: 'Other'),
  const Payment(
      'Kotak credit card through UPI',
      'VM-KOTAKB-S',
      'INR 320 spent on Kotak Credit Card x5678 on 05-DEC-2026 at '
          'UPI-634000000016-BIRYANI HOUSE. Avl limit INR 45678.90 Fraud? '
          'https://example.invalid/q',
      amount: 320,
      name: 'Biryani House',
      account: '5678',
      ref: '634000000016',
      category: 'Food'),
  const Payment(
      'Kotak UPI received',
      'VM-KOTAKB-S',
      'Received Rs.2000.00 in your Kotak Bank AC X1234 from asha.demo@okaxis on '
          '05-12-26.UPI Ref:634000000036.',
      type: 'credit',
      amount: 2000,
      name: 'Asha Demo',
      account: '1234',
      ref: '634000000036',
      category: 'Income'),
  const Payment(
      'Kotak cashback, "sent to your" account',
      'VM-KOTAKB-S',
      'Cashback of Rs.25.00 has been sent to your Kotak Bank A/c x1234. Credited on '
          '05-12-26. UPI Ref 634000000037',
      type: 'credit',
      amount: 25,
      name: 'Unknown',
      account: '1234',
      ref: '634000000037',
      category: 'Other'),

  // ─── Other banks ───────────────────────────────────────────────
  Payment(
      'PNB UPI',
      'VM-PNBSMS-S',
      'A/c X1234 debited INR 141.50 Dt 05-12-26 13:22:45 to CITY PHARMACY thru '
          'UPI:634000000017.Bal INR 12345.67 Not u?Fwd this SMS to 5550000000 to block '
          'UPI.Download PNB ONE-PNB',
      amount: 141.50,
      name: 'City Pharmacy',
      account: '1234',
      ref: '634000000017',
      category: 'Health',
      time: _at(13, 22)),
  const Payment(
      'PNB debit card',
      'VM-PNBSMS-S',
      'Ac XX1234 Debited by INR 799.00 thru Debitcard XXXX5678 at SUNNY TRENDS on '
          '05-12-2026. Aval Bal INR 12345.67-PNB',
      amount: 799,
      name: 'Sunny Trends',
      account: '1234',
      category: 'Other'),
  Payment(
      'PNB to another account',
      'VM-PNBSMS-S',
      'Your a/c no XX1234 is debited for Rs 1000 on 05-12-26 12:00:00 and a/c XX456 '
          'credited (IMPS Ref no 634000000044) .If not done by you, pl. forward this SMS '
          'to 5550000000. Download PNB ONE.-PNB',
      amount: 1000,
      name: 'Account ••456',
      account: '1234',
      ref: '634000000044',
      category: 'Other',
      time: _at(12, 0)),
  Payment(
      'PNB, no name given',
      'VM-PNBSMS-S',
      'Ac XX1234 Debited with Rs.1500.00, 05-12-2026 10:11:12. Aval Bal Rs.12345.67 CR. '
          'Helpline 18000000/18000001-PNB',
      amount: 1500,
      name: 'Unknown',
      account: '1234',
      category: 'Other',
      time: _at(10, 11)),
  const Payment('PNB UPI received', 'VM-PNBSMS-S',
      'A/c X1234 credited INR 2000.00 From ASHA K/UPI:634000000038. Bal INR 12345.67-PNB',
      type: 'credit',
      amount: 2000,
      name: 'Asha K',
      account: '1234',
      ref: '634000000038',
      category: 'Income'),
  Payment(
      'Bank of Baroda UPI, "Dr." and "Cr."',
      'AD-BOBTXN-S',
      'Rs.450.00 Dr. from A/C XXXXXX1234 and Cr. to swiggy@icici. Ref:634000000018. '
          'AvlBal:Rs12345.67(2026:12:05 13:22:45). Not you? Call 18000000/5000-BOB',
      amount: 450,
      name: 'Swiggy',
      account: '1234',
      ref: '634000000018',
      category: 'Food',
      time: _at(13, 22)),
  Payment(
      'Bank of Baroda transfer',
      'AD-BOBSMS-S',
      'Rs.1500 transferred from A/c ...1234 to:Loan Recovery Fo. Total '
          'Bal:Rs.12345.67CR. Avlbl Amt:Rs.12345.67(05-12-2026 13:22:45) - Bank of Baroda',
      amount: 1500,
      name: 'Loan Recovery Fo',
      account: '1234',
      category: 'Other',
      time: _at(13, 22)),
  Payment(
      'BOBCARD',
      'JM-BOBCRD-S',
      'ALERT: INR 2,499.00 is spent on your BOBCARD ending 5678 at SUNNY TRENDS on '
          '05-12-2026 18:22:10. Available credit limit is Rs 45,678.00 -Bank of Baroda',
      amount: 2499,
      name: 'Sunny Trends',
      account: '5678',
      category: 'Other',
      time: _at(18, 22)),
  Payment(
      'Bank of Baroda UPI received, time with PM',
      'AD-BOBTXN-S',
      'Dear BOB UPI User: Your account is credited with INR 2000.00 on 2026-12-05 '
          '06:12:01 PM by UPI Ref No 634000000039; AvlBal: Rs12345.67 - BOB',
      type: 'credit',
      amount: 2000,
      name: 'Unknown',
      ref: '634000000039',
      category: 'Income',
      time: _at(18, 12)),
  const Payment(
      'Bank of Baroda cash paid in',
      'AD-BOBSMS-S',
      'Rs.10000.00 deposited in cash to A/c XX1234 on 05-12-2026. AvlBal:Rs22345.67 -Bank '
          'of Baroda',
      type: 'credit',
      amount: 10000,
      name: 'Cash deposit',
      account: '1234',
      category: 'Income'),
  const Payment(
      'Canara UPI, name with initials',
      'VK-CANBNK-S',
      'Dear Customer, Acct XXX123 Dr. INR 45.00 on 05/12/26 to M. K. STORES; UPI: '
          '634000000019; Bal INR 12,345.67.Not you? SMS BLOCKUPI to 5550000000-CanaraBank',
      amount: 45,
      name: 'M. K. Stores',
      account: '123',
      ref: '634000000019',
      category: 'Other'),
  const Payment(
      'Canara, older wording',
      'VK-CANBNK-S',
      'An amount of INR 450.00 has been DEBITED to your account XXX1234 on 05/12/2026. '
          'Total Avail.bal INR 12,345.67. - Canara Bank',
      amount: 450,
      name: 'Unknown',
      account: '1234',
      category: 'Other'),
  const Payment(
      'Canara IMPS received',
      'VK-CANBNK-S',
      'A/c XX123 Cr INR 2,000.00 on 05/12/26 from ASHA K; IMPS: 634000000040; Bal INR '
          '12,345.67-CanaraBank',
      type: 'credit',
      amount: 2000,
      name: 'Asha K',
      account: '123',
      ref: '634000000040',
      category: 'Income'),
  Payment(
      'Union Bank UPI, no name given',
      'VM-UNIONB-S',
      'A/c *1234 Debited for Rs:450.00 on 05-12-2026 13:22:45 by Mob Bk ref no '
          '634000000020 Avl Bal Rs:12345.67.If not you, Call 18000000000 -Union Bank of India',
      amount: 450,
      name: 'Unknown',
      account: '1234',
      ref: '634000000020',
      category: 'Other',
      time: _at(13, 22)),
  Payment(
      'Union Bank UPI, newer wording',
      'VM-UNIONB-S',
      'Union Bank of India A/c*1234 Dr Rs75.00 on 05-12-26 13:22 by MB 634000000021 NIGHT '
          'OWL CINEMA, Bal Rs12345.67 Not U?Call 18000000000/SMS BLOCK 1234 to 5550000000',
      amount: 75,
      name: 'Night Owl Cinema',
      account: '1234',
      ref: '634000000021',
      category: 'Entertainment',
      time: _at(13, 22)),
  Payment(
      'Union Bank UPI received, with a warning about OTPs',
      'VM-UNIONB-S',
      'A/c *1234 Credited for Rs:2000.00 on 05-12-2026 18:12:01 by Mob Bk ref no '
          '634000000041 Avl Bal Rs:12345.67.Never Share OTP/PIN/CVV-Union Bank of India',
      type: 'credit',
      amount: 2000,
      name: 'Unknown',
      account: '1234',
      ref: '634000000041',
      category: 'Income',
      time: _at(18, 12)),
  Payment(
      'IDFC FIRST Bank',
      'BP-IDFCFB-S',
      'Your A/C XXXXXXX1234 is debited by INR 450.00 on 05/12/26 13:22. New Bal :INR '
          '12,345.67. Team IDFC FIRST Bank',
      amount: 450,
      name: 'Unknown',
      account: '1234',
      category: 'Other',
      time: _at(13, 22)),
  const Payment(
      'IndusInd UPI',
      'VM-INDUSB-S',
      'A/C *XX1234 debited by Rs 450.00 towards green.grocer@icici. RRN:634000000022. Not '
          'You? call 18000000000- IndusInd Bank.',
      amount: 450,
      name: 'Green Grocer',
      account: '1234',
      ref: '634000000022',
      category: 'Food'),
  Payment(
      'IndusInd card, time with pm',
      'VM-INDUSB-S',
      'INR 1,250.00 spent on IndusInd Card XX5678 on 05-12-2026 06:22:10 pm at INSTAMART. '
          'Avl Lmt: INR 45,678.00. To dispute, call 18000000000/SMS BLOCK 5678 to 5550000',
      amount: 1250,
      name: 'Instamart',
      account: '5678',
      category: 'Food',
      time: _at(18, 22)),
  const Payment(
      'IndusInd, account with open digits',
      'VM-INDUSB-S',
      'INR 1,101.53 debited from your A/C 201***001234 towards Debit Card Purchase. Avl BAL '
          'INR 400.20 - Not you? Call 18000000000 to report issue - IndusInd Bank.',
      amount: 1101.53,
      name: 'Debit Card Purchase',
      account: '1234',
      category: 'Other'),
  const Payment(
      'IndusInd IMPS received',
      'VM-INDUSB-S',
      'Your account XXXXXXX1234 is credited by Rs.2000 on 05-12-26 received from account '
          'XXXXXXX9876/ASHA K (IMPS Ref no. 634000000042). Call 18000000000 to report '
          'issue-IndusInd Bank',
      type: 'credit',
      amount: 2000,
      name: 'Asha K',
      account: '1234',
      ref: '634000000042',
      category: 'Income'),
  const Payment(
      'IndusInd refund to a card',
      'VM-INDUSB-S',
      'Dear Customer, refund of INR 999.00 from Swiggy has been credited to your IndusInd '
          'Bank Credit Card XX5678 on 05-Dec-26 and the refund amount has been adjusted '
          'against the outstanding on your card account - IndusInd Bank',
      type: 'credit',
      amount: 999,
      name: 'Swiggy',
      account: '5678',
      category: 'Food'),
  Payment(
      'Federal Bank UPI to an address',
      'AD-FEDBNK-S',
      'Rs 450.00 debited via UPI on 05-12-2026 13:22:45 to VPA swiggy.food@paytm.Ref No '
          '634000000023.Small txns?Use UPI Lite!-Federal Bank',
      amount: 450,
      name: 'Swiggy Food',
      ref: '634000000023',
      category: 'Food',
      time: _at(13, 22)),
  Payment(
      'Federal Bank UPI, newer wording',
      'AD-FEDBNK-S',
      'Debited Rs 120.00 from a/c X1234 on 05Dec26 13:22 via UPI to chai.point@okaxis. Ref '
          '634000000024.Bal Rs 12345.67. Not you?Call 18000000000 -Federal Bank',
      amount: 120,
      name: 'Chai Point',
      account: '1234',
      ref: '634000000024',
      category: 'Food',
      time: _at(13, 22)),
  Payment(
      'Federal Bank cash machine, no account named',
      'AD-FEDBNK-S',
      'Rs 1500 withdrawn@ MARKET ROAD on 05DEC26 17:59 Bal Rs 7517.94 Ref 634000000045. Not '
          'you? Call 18000000000/ SMS NO 5678 to 5550000000 -Federal Bank',
      amount: 1500,
      name: 'ATM withdrawal',
      ref: '634000000045',
      category: 'Other',
      time: _at(17, 59)),
  const Payment(
      'Federal Bank, subscription charged',
      'AD-FEDBNK-S',
      'Hi, payment of INR 649.00 for Netflix via e-mandate ID: NX123XYZABC on Federal Bank '
          'Debit Card 5678 is processed successfully. To manage, visit: '
          'https://example.invalid/si T&CA - Federal Bank',
      amount: 649,
      name: 'Netflix',
      account: '5678',
      category: 'Entertainment'),
  const Payment(
      'Federal Bank card, "txn was successful"',
      'AD-FEDSCP-S',
      'Hi! Your txn of ₹599.99 at Blue Door Cafe on your Scapia Federal Visa credit card '
          "was successful. And you've earned 10% rewards on this spend! Not you? Go to "
          'Scapia support on the app or call 18000000000. -Federal Bank',
      amount: 599.99,
      name: 'Blue Door Cafe',
      category: 'Food'),
  Payment(
      'Federal Bank cash paid in, no space after the amount',
      'AD-FEDBNK-S',
      'Hi,Rs.9999credited in your A/c XX1234 on 05DEC2026 18:12:01 using cash deposit '
          'machine at FBL-EXAMPLE TOWN. Current Bal: Rs.12345.67 - Federal Bank',
      type: 'credit',
      amount: 9999,
      name: 'Cash deposit',
      account: '1234',
      category: 'Income',
      time: _at(18, 12)),
  Payment(
      'Yes Bank card through UPI',
      'CP-YESBNK-S',
      'INR 120.00 spent on YES BANK Card X5678 @UPI_CHAI POINT 05-12-2026 06:22:10 pm. Avl '
          'Lmt INR 45,678.00. SMS BLKCC 5678 to 5550000000 if not you',
      amount: 120,
      name: 'Chai Point',
      account: '5678',
      category: 'Food',
      time: _at(18, 22)),
  const Payment(
      'Indian Bank UPI',
      'AD-INDBNK-S',
      'Sent Rs.250.00 from A/c *1234 on 05-12-26 to NARMADA FOODS.RRN 634000000025.Avl Bal '
          'Rs.12345.67.Not you? SMS BLOCK to 5550000000-Indian Bank',
      amount: 250,
      name: 'Narmada Foods',
      account: '1234',
      ref: '634000000025',
      category: 'Food'),
  const Payment(
      'Bank of India UPI, "debited ... and credited to"',
      'JD-BOIIND-S',
      'Rs.450.00 debited A/cXX1234 and credited to SAI MEDICALS via UPI Ref No '
          '634000000026 on 05Dec26. Call 18000000000, if not done by you. -BOI',
      amount: 450,
      name: 'Sai Medicals',
      account: '1234',
      ref: '634000000026',
      category: 'Health'),
  const Payment(
      'Bank of India NEFT received',
      'JD-BOIIND-S',
      'BOI - Rs 5,000.00 Credited in your Ac XX1234 on 05-12-2026 By NEFTINWARD '
          'CITIN00000000003/ACME SOFTWARE .Avl Bal 12345.67',
      type: 'credit',
      amount: 5000,
      name: 'Acme Software',
      account: '1234',
      category: 'Income'),
  const Payment(
      'IDBI UPI, balance between amount and name',
      'BZ-IDBIBK-S',
      'IDBI Bank Acct XX1234 debited for Rs 450.00 on 05-Dec-26; Bal Rs 12345.67 CITY '
          'BOOKSTORE credited. UPI:634000000027. To Block UPI send SMS UPIBLOCK <Mob. No> '
          'to 5550000000 or call 18000000000-IDBI Bank',
      amount: 450,
      name: 'City Bookstore',
      account: '1234',
      ref: '634000000027',
      category: 'Education'),

  // ─── Payment apps ──────────────────────────────────────────────
  const Payment(
      'Paytm wallet',
      'VM-PAYTMB-S',
      'Rs.200.00 paid to CHAI POINT from Paytm Balance. Updated Balance: Paytm Wallet- Rs '
          '345.67. More Details: https://example.invalid/p',
      amount: 200,
      name: 'Chai Point',
      category: 'Food'),
  const Payment(
      'PhonePe wallet',
      'VM-PHONPE-S',
      "You've paid Rs.99.00 via PhonePe wallet for LITTLE KIRANA STORE. Not you? Call us "
          'on 080-00000000. Remaining balance: Rs.9. To top-up click '
          'https://example.invalid/w',
      amount: 99,
      name: 'Little Kirana Store',
      category: 'Food'),
  const Payment(
      'PhonePe UPI',
      'VM-PHONPE-S',
      "You've paid Rs.250.00 to CITY WATER SUPPLY via UPI from your bank account. Not you? "
          'Call us on 080-00000000.',
      amount: 250,
      name: 'City Water Supply',
      category: 'Utilities'),
  const Payment(
      'Amazon Pay balance',
      'VM-AMZPAY-S',
      'Payment of Rs 299.00 using Amazon Pay balance is successful at BOOKMYSHOW. Updated '
          'balance is Rs 701.00.',
      amount: 299,
      name: 'Bookmyshow',
      category: 'Entertainment'),
];

const noPayments = <NoPayment>[
  // One-time passwords
  NoPayment(
      'OTP in front',
      'VM-HDFCBK-S',
      '482913 is your OTP for a payment of Rs.1,299.00 at AMAZON on your HDFC Bank Card '
          'ending 5678. Do not share it with anyone.',
      'code'),
  NoPayment(
      'OTP behind',
      'JM-ICICIT-S',
      'OTP is 482913 for transaction of INR 1299.00 on ICICI Bank Credit Card XX6789 at '
          'AMAZON. Valid till 18:22:10. The amount is debited after you enter it.',
      'code'),
  NoPayment(
      'One-Time Password, written out',
      'JM-ICICIT-S',
      '482913 is One-Time Password for INR 1,299.00 transaction towards SAMPLE SHOP using '
          'ICICI Bank Card XX6789. OTPs are SECRET. DO NOT disclose it to anyone.',
      'code'),
  NoPayment(
      'OTP, short',
      'VM-UNIONB-S',
      'OTP 482913 for A/c*1234 Dr Rs999.99. Do not share. -Union Bank of India',
      'code'),

  // Payments that are only announced
  NoPayment(
      'HDFC reminder before a subscription',
      'VM-HDFCBK-S',
      'E-Mandate!\nRs.649.00 will be deducted on 07/12/26, 00:00:00\nFor NETFLIX mandate\n'
          'UMN 0a1b2c3d@ybl\nMaintain Balance\n-HDFC Bank',
      'nothing paid'),
  NoPayment(
      'ICICI reminder, with the reference of the later payment',
      'JM-ICICIT-S',
      'Your account will be debited with Rs 649.00 on 07-Dec-26 towards Netflix '
          'Entertainment Ser for AutoPay MERCHANTMANDATE, RRN 634000000009-ICICI Bank.',
      'nothing paid'),
  NoPayment(
      'Federal Bank reminder',
      'AD-FEDBNK-S',
      'Hi, payment due for Netflix,INR 649.00 on 07/12/2026 will be processed using '
          'Federal Bank Debit Card 5678. To cancel, visit https://example.invalid/si',
      'nothing paid'),
  NoPayment(
      'Canara reminder that says "Cr"',
      'VK-CANBNK-S',
      'Reminder: your scheduled IMPS, Cr INR 500.00 to A/c XX123, runs on 07/12/26. -Canara '
          'Bank',
      'reminder'),
  NoPayment(
      'Refund that is still on its way',
      'VM-MYNTRA-S',
      'Refund of Rs.799.00 for your order is initiated. It will be credited to your '
          'account in 5-7 working days.',
      'nothing paid'),
  NoPayment(
      'Fraud: money "waiting to be credited"',
      'VM-SBIKYC',
      'Rs.10,000 is waiting to be credited to your A/c. Complete your KYC today: '
          'https://example.invalid/kyc',
      'nothing paid'),

  // Requests
  NoPayment(
      'Google Pay request',
      'VM-HDFCBK-S',
      'SWIGGY has requested money from you on Google Pay. On approving the request, INR '
          '450.00 will be debited from your A/c - HDFC Bank',
      'request'),
  NoPayment(
      'Payment request',
      'CP-YESBNK-S',
      'Payment request of INR 999.99 from shop.demo@upi. Ignore if already paid. A/c '
          'XX1234 -Yes Bank',
      'request'),

  // Failed payments
  NoPayment(
      'UPI payment failed',
      'VM-HDFCBK-S',
      'Your UPI transaction of Rs.450.00 to swiggy@icici has failed. If debited, the '
          'amount will be reversed to your A/c XX1234. -HDFC Bank',
      'failed'),
  NoPayment(
      'Card payment failed',
      'AD-FEDBNK-S',
      'Hi, txn of Rs. 1250.00 using card XX**5678 failed due to insufficient funds. '
          'Current Bal: Rs.120.00. Call 18000000000 if txn not initiated by you -Federal Bank',
      'failed'),
  NoPayment(
      'Card declined',
      'VM-HDFCBK-S',
      'Rs.1,299.00 spent on HDFC Bank Card x5678 at AMAZON was declined: incorrect PIN.',
      'failed'),
  NoPayment(
      'Could not be processed',
      'VM-PNBSMS-S',
      'Rs.12345 paid from A/c XX1234 could not be processed. Please try again later.',
      'failed'),

  // Offers
  NoPayment(
      'Loan offer that says "credited"',
      'JM-ICICIT-S',
      'Get a Personal Loan up to Rs 5 lakh credited to your Savings Account through ICICI '
          'Bank. Give a missed call to 5550000000. T&Cs apply.',
      'offer'),
  NoPayment(
      'EMI offer that repeats a purchase',
      'VM-HDFCBK-S',
      'More spends, smaller payments. Convert Rs.9999 spent on your HDFC Bank Credit Card '
          'ending xx5678 to SmartEMI: https://example.invalid/e T&C',
      'offer'),
  NoPayment(
      'Cashback offer',
      'VK-CANBNK-S',
      'Get Rs.100 credited to your A/c on your first UPI payment. Valid till 31/12/26. T&C '
          'apply.-Canara Bank',
      'offer'),
  NoPayment(
      'Congratulations',
      'VM-GAMEZN-S',
      'Congratulations! Rs.2,000 credited to your GameZone wallet. Play now: '
          'https://example.invalid/g',
      'offer'),
  NoPayment('Sender marked as advertising', 'VM-GAMEZN-P',
      'Rs.500 credited to your GameZone wallet. Play now!', 'offer'),

  // Standing orders that are set up, not paid
  NoPayment(
      'UPI mandate created',
      'VM-PNBSMS-S',
      'Your UPI-Mandate is successfully created towards Google and Rs.1999.00 can be '
          'debited from A/c No.XXXXXX1234. UMN:0a1b2c3d@ybl-PNB',
      'mandate'),
  NoPayment(
      'NACH mandate received',
      'VM-HDFCBK-S',
      'HDFC Bank NACH Mandate: Rs. 100000.00 UMRN:HDFC7000000000000000 from A/c XX1234 '
          'received today for processing.',
      'mandate'),
  NoPayment(
      'Card mandate registered',
      'JD-SBICRD-S',
      'E-mandate registered successfully for STREAMBOX on your SBI Credit Card ending 9876 '
          'for a maximum of Rs.15,000.00. - SBI Card',
      'mandate'),

  // Thanks for money that the bank reports in a message of its own
  NoPayment(
      'Card bill paid (ICICI)',
      'JM-ICICIT-S',
      'Payment of Rs 5,000.00 has been received on your ICICI Bank Credit Card XX6789 '
          'through Bharat Bill Payment System on 05-DEC-26.',
      'receipt'),
  NoPayment(
      'Card bill paid (SBI Card)',
      'JD-SBICRD-S',
      'Your payment of Rs.9,999.99 has been credited to your SBI Credit Card ending with '
          '9876. Your available limit is Rs.90,000.00.',
      'receipt'),
  NoPayment(
      'Card bill paid (PNB)',
      'VM-PNBSMS-S',
      'Thank you Rs.5000.00/- has been received as payment towards your PNB credit card '
          'XX5678 via Online Payment. Your available credit limit is Rs.90000. - PNB',
      'receipt'),
  NoPayment(
      'Card bill paid (BOBCARD)',
      'JM-BOBCRD-S',
      'Payment of Rs 1317.80 received for your BOBCARD ending 5678 on 2026-12-05.',
      'receipt'),
  NoPayment(
      'Card bill paid through an app',
      'AD-CREDIN-S',
      'Payment of Rs.50,000 has been successfully credited towards your HDFC Bank Credit '
          'Card. -CRED',
      'receipt'),
  NoPayment(
      'Phone bill paid',
      'VM-AIRTEL-S',
      'We have received payment of Rs.799.00 for your mobile bill via UPI. Txn ID '
          '634000000050. -Airtel',
      'receipt'),
  NoPayment(
      'Transfer has arrived at the other bank',
      'JM-ICICIT-S',
      'ICICI BANK NEFT Transaction with reference number IN00000000000001 for Rs. 3000.00 '
          'has been credited to the beneficiary account on 05-12-2026 at 18:12:01',
      'receipt'),
  NoPayment(
      'Transfer has arrived at the other person',
      'AD-FEDBNK-S',
      'Meera has received Rs 3000.00 from your A/c XX1234 via NEFT on 05-12-2026 18:12:01. '
          'Ref no. FDRLM0000000001 - Federal Bank',
      'receipt'),
  NoPayment(
      'Interest on a deposit',
      'VM-INDUSB-S',
      'Net interest INR 950.00 paid on your IndusInd Deposit A/c No 300***123456 on '
          '05/12/26. Call 18000000000 for assistance - IndusInd Bank',
      'receipt'),

  // Shops
  NoPayment(
      'Order in a shop',
      'VM-SHOPPY-S',
      'Your order #1234 of Rs.450 was successful. It will arrive at 8 pm.',
      'no account named'),
  NoPayment(
      'Phone recharged',
      'VM-JIOPAY-S',
      'Recharge Successful for Jio Number : 5550001234. Rs. 299.00 paid. Transaction ID : '
          'BR000EXAMPLE',
      'no account named'),

  // Messages with amounts in which nobody pays
  NoPayment(
      'Electricity bill',
      'VM-HDFCBK-S',
      'New Bill Alert: Your electricity bill 1234567890 of Rs.1,234.00 is due on '
          '15-Dec-2026. To pay, use your HDFC Bank account. Ignore if paid',
      'reminder'),
  NoPayment(
      'Card statement',
      'VM-HDFCBK-S',
      'HDFC Bank Credit Card XX5678 Statement: Total due: Rs.12,345.00 Min.due: Rs.620.00 '
          'Pay by 20-12-2026. Ignore if already paid',
      'nothing paid'),
  NoPayment(
      'Balance',
      'VM-HDFCBK-S',
      'Available Bal in HDFC Bank A/c XX1234 as on yesterday:04-DEC-26 is INR 12,345.67. '
          'Cheques are subject to clearing.',
      'nothing paid'),
  NoPayment(
      'New card limit',
      'AX-AXISBK-S',
      'The credit limit of your Axis Bank Credit Card XX4321 is now Rs 1,50,000.',
      'nothing paid'),
  NoPayment(
      'Money held for shares',
      'VM-HDFCBK-S',
      'Rs.14,900.00 has been blocked in your A/c XX1234 for the IPO application of EXAMPLE '
          'LTD. -HDFC Bank',
      'nothing paid'),
  NoPayment(
      'Foreign currency: only the limit is in rupees',
      'JM-ICICIT-S',
      'USD 19.99 spent using ICICI Bank Card XX6789 on 05-Dec-26 on STREAMBOX. Avl Limit: '
          'INR 1,23,456.00. If not you, call 1800 0000',
      'nothing paid'),

  // Messages from a phone number
  NoPayment(
      'Fraud: "sent by mistake"',
      '+915550001234',
      'Rs.5,000.00 credited to your A/c XX1234 on 05-12-26 by mistake. Please send it back.',
      'phone number'),
  NoPayment(
      'A friend',
      '5550001234',
      'I paid Rs.500 for the dinner with my card, you owe me 250',
      'phone number'),
];
