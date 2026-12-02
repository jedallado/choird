import 'package:timeago/timeago.dart' as timeago;

/// Short labels for posts and comments: `5mins`, `10hrs`, `yesterday`, `6d`.
class ShortTimeMessages implements timeago.LookupMessages {
  @override
  String prefixAgo() => '';

  @override
  String prefixFromNow() => '';

  @override
  String suffixAgo() => '';

  @override
  String suffixFromNow() => '';

  @override
  String lessThanOneMinute(int seconds) => 'now';

  @override
  String aboutAMinute(int minutes) => '1min';

  @override
  String minutes(int minutes) => '${minutes}mins';

  @override
  String aboutAnHour(int minutes) => '1hr';

  @override
  String hours(int hours) => '${hours}hrs';

  @override
  String aDay(int hours) => 'yesterday';

  @override
  String days(int days) => '${days}d';

  @override
  String aboutAMonth(int days) => '1mo';

  @override
  String months(int months) => '${months}mo';

  @override
  String aboutAYear(int year) => '1y';

  @override
  String years(int years) => '${years}y';

  @override
  String wordSeparator() => ' ';
}

bool _messagesReady = false;

String formatRelativeTime(DateTime time, {DateTime? clock}) {
  if (!_messagesReady) {
    timeago.setLocaleMessages('en_short', ShortTimeMessages());
    _messagesReady = true;
  }

  return timeago.format(time, clock: clock, locale: 'en_short');
}
