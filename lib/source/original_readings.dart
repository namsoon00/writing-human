// Readings checked against the 1955 edition used by the catalog.
const _starryNightReadings = {
  '季': '계',
  '節': '절',
  '來': '내',
  '日': '일',
  '靑': '청',
  '春': '춘',
  '追': '추',
  '憶': '억',
  '憧': '동',
  '憬': '경',
  '詩': '시',
  '小': '소',
  '學': '학',
  '校': '교',
  '冊': '책',
  '床': '상',
  '佩': '패',
  '鏡': '경',
  '玉': '옥',
  '異': '이',
  '國': '국',
  '少': '소',
  '女': '녀',
  '人': '인',
  '北': '북',
  '間': '간',
  '島': '도',
};

final _reviewedHanja = RegExp('[${_starryNightReadings.keys.join()}]');

/// Keeps the same UTF-16 offsets as the saved edition, including line breaks.
String originalHangulReading(String text, String citation) {
  if (!citation.endsWith(
    'https://ko.wikisource.org/w/index.php?oldid=387769',
  )) {
    return text;
  }
  return text.replaceAllMapped(
    _reviewedHanja,
    (match) => _starryNightReadings[match[0]]!,
  );
}
