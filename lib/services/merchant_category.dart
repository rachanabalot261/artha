/// The category of a payment, guessed from the name of the shop or person.
///
/// Only the name is looked at, never the whole message: "Available balance"
/// contains "lab", and that would make every payment a doctor's bill.
String categoryOf(String name) {
  for (final MapEntry(key: category, value: words) in _words.entries) {
    if (words.hasMatch(name)) return category;
  }
  return 'Other';
}

// Short words need \b on both sides ("ola" is also in "cola"), longer ones may
// be the start of a word ("domino" for "Dominos").
final Map<String, RegExp> _words = {
  // Paying the card bill is no spending: the purchases were counted already.
  'Transfer': _any(r'cred\b|cred club|credit card|sbi ?card|card payment'),
  // Before Shopping and Transport: "Amazon Prime", "Google Play"
  'Subscriptions': _any(
      r'subscription|membership|amazon prime|google (?:one|play)'
      r'|youtube|icloud|apple\b|linkedin|github|notion|adobe|microsoft|openai'),
  'Entertainment': _any(r'netflix|spotify|prime video|hotstar|jiohotstar'
      r'|sony ?liv|zee5|gaana|bookmyshow|pvr\b|inox|cinema|theatre|steam\b'),
  'Food': _any(r'swiggy|zomato|domino|pizza|kfc\b|mcdonald|burger|subway'
      r'|restaurant|cafe|coffee|chai\b|tea\b|dhaba|biryani|bakery|sweets|juice'
      r'|food|canteen|blinkit|zepto|instamart|bigbasket|dmart|avenue supe'
      r'|kirana|grocer|supermarket|provision'),
  'Transport': _any(r'uber|ola\b|olacabs|rapido|metro\b|irctc|railway|redbus'
      r'|indigo|air india|akasa|spicejet|makemytrip|petrol|fuel|bpcl|hpcl|iocl'
      r'|indian oil|fastag|toll\b|parking'),
  'Shopping': _any(r'amazon|flipkart|myntra|ajio|nykaa|meesho|croma|reliance'
      r'|decathlon|ikea|zara\b|westside|shoppers stop|big bazaar|mall\b'
      r'|fashion|textile|footwear|electronics'),
  'Health': _any(r'pharm|medical|medicine|medplus|apollo|hospital|clinic|doctor'
      r'|dr\b|diagnostic|dental|dentist|1mg|cult ?fit|gym\b'),
  'Utilities':
      _any(r'electricity|bescom|mseb|tata power|adani|water\b|broadband'
          r'|airtel|jio\b|bsnl|vodafone|vi\b|recharge|dth\b|gas\b|indane'),
  'Education': _any(r'school|college|university|tuition|coaching|udemy|coursera'
      r'|unacademy|book ?store|stationer|exam'),
  'Rent': _any(r'rent\b|rental|hostel|landlord|housing|apartment|maintenance'),
};

RegExp _any(String words) => RegExp('\\b(?:$words)', caseSensitive: false);
