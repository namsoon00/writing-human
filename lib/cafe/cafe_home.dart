import '../data/model.dart';
import '../data/writing_title.dart';

/// The text and location of a line in the edition the reader opened.
class CafeLineBookmark {
  const CafeLineBookmark(this.original, this.range);

  static const maxLineLength = 320;

  final RegisteredOriginal original;
  final PencilMark range;

  String get line => original.text.substring(range.start, range.end);
  String get title => originalWritingTitle(original);
  String get credit {
    final fields = original.citation.trim().split(' · ');
    if (title.isEmpty || fields.length < 2) return title;
    final author = fields[1].trim();
    return author.isEmpty ||
            author.contains('\n') ||
            RegisteredOriginal.webLink(author) != null
        ? title
        : '$author · $title';
  }

  static bool accepts(String text, PencilMark range) =>
      range.end - range.start <= maxLineLength &&
      validOriginalRange(text, range);

  Json toJson() => {'original': original.toJson(), 'range': range.toJson()};

  factory CafeLineBookmark.read(Json json) {
    final original = RegisteredOriginal.fromJson(json['original'] as Json);
    final range = PencilMark.fromJson(json['range'] as Json);
    if (!accepts(original.text, range)) {
      throw const FormatException('Invalid cafe line bookmark');
    }
    return CafeLineBookmark(original, range);
  }
}

/// Personal room choices. These are independent of manuscripts and editor state.
class CafeHome {
  const CafeHome({
    this.mood = 0,
    this.topic = 0,
    this.seat,
    this.chair,
    this.pinned,
    this.lineBookmark,
  });
  final int mood, topic;
  final String? seat, chair, pinned;
  final CafeLineBookmark? lineBookmark;
  CafeHome copy({
    int? mood,
    int? topic,
    String? seat,
    String? chair,
    String? pinned,
    CafeLineBookmark? lineBookmark,
    bool clearChair = false,
    bool clearPinned = false,
    bool clearLineBookmark = false,
  }) => CafeHome(
    mood: mood ?? this.mood,
    topic: topic ?? this.topic,
    seat: seat ?? this.seat,
    chair: clearChair ? null : chair ?? this.chair,
    pinned: clearPinned ? null : pinned ?? this.pinned,
    lineBookmark: clearLineBookmark ? null : lineBookmark ?? this.lineBookmark,
  );
  Map<String, dynamic> toJson() => {
    'mood': mood,
    'topic': topic,
    'seat': seat,
    'chair': chair,
    'pinned': pinned,
    if (lineBookmark case final line?) 'lineBookmark': line.toJson(),
  };
  factory CafeHome.read(dynamic value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid cafe home');
    }
    for (final key in ['mood', 'topic']) {
      if (value[key] is! int || value[key] < 0 || value[key] > 2) {
        throw const FormatException('Invalid cafe atmosphere');
      }
    }
    final seat = value['seat'],
        chair = value['chair'],
        pinned = value['pinned'],
        lineBookmark = value['lineBookmark'];
    if (seat != null &&
        !const {
          'window',
          'windowMiddle',
          'windowRear',
          'shared',
          'quiet',
          'garden',
        }.contains(seat)) {
      throw const FormatException('Invalid favorite seat');
    }
    if (chair != null &&
        (chair is! String ||
            chair.length > 100 ||
            !RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(chair))) {
      throw const FormatException('Invalid favorite chair');
    }
    if (pinned != null &&
        (pinned is! String || pinned.trim().isEmpty || pinned.length > 320)) {
      throw const FormatException('Invalid personal sentence');
    }
    return CafeHome(
      mood: value['mood'],
      topic: value['topic'],
      seat: seat,
      chair: chair,
      pinned: pinned,
      lineBookmark: lineBookmark == null
          ? null
          : CafeLineBookmark.read(lineBookmark as Json),
    );
  }
}

class CafeSentence {
  const CafeSentence(this.id, this.topic, this.text, {this.sourceCitation});
  final String id, topic, text;
  final String? sourceCitation;
  String get citation => sourceCitation ?? '쓰는 인간 · $topic';
}

/// Original editorial copy for this app, not attributed quotations or a live feed.
class CafeEditorial {
  static const topics = ['지친 날', '다시 시작하는 날', '그냥 좋은 날'];
  static const sentences = [
    CafeSentence('rest-0', '지친 날', '오늘 다 하지 못한 일은\n오늘의 나를\n다 말해 주지 않는다.'),
    CafeSentence('rest-1', '지친 날', '잠깐 멈춘 자리에도\n내가 지나온 시간이\n조용히 쌓여 있다.'),
    CafeSentence('begin-0', '다시 시작하는 날', '다음 문장은\n지금의 내가 골라도\n좋다.'),
    CafeSentence('begin-1', '다시 시작하는 날', '오래 덮어 둔 책도\n펼친 자리에서\n다시 시작된다.'),
    CafeSentence('ordinary-0', '그냥 좋은 날', '빛이 머문 자리에서\n평범한 하루의 모서리가\n반짝였다.'),
    CafeSentence('ordinary-1', '그냥 좋은 날', '좋아하는 문장 곁에\n오늘의 나를 잠시\n놓아두었다.'),
  ];
  static int day(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(2026)).inDays;
  static CafeSentence today(DateTime date, int topic) =>
      sentences[topic * 2 + day(date) % 2];
  // The daily card is independent of the optional mood-based collection.
  static const dailyLines = [
    '한 줄을 쓰는 동안 창밖의 빛이 조금 옮겨 갔다.',
    '오늘 다 하지 못한 일은 오늘의 나를 다 말해 주지 않는다.',
    '빈 종이에는 아직 아무것도 서두를 이유가 없다.',
    '좋아하는 문장 곁에 오늘의 나를 잠시 놓아두었다.',
    '빛이 머문 자리에서 평범한 하루의 모서리가 반짝였다.',
    '잠깐 멈춘 자리에도 내가 지나온 시간이 조용히 쌓여 있다.',
    '가만히 귀를 기울이니 먼 곳의 소리가 가까워졌다.',
    '오래 덮어 둔 책도 펼친 자리에서 다시 시작된다.',
    '천천히 읽은 문장은 집에 가는 길에도 따라왔다.',
    '차가 식어 가는 동안 마음은 제 온도로 돌아왔다.',
    '책갈피가 꽂힌 곳에 어제의 생각이 남아 있었다.',
    '다음 문장은 지금의 내가 골라도 좋다.',
    '아침에 놓친 빛이 저녁 창에 와 있었다.',
    '한 단어를 오래 바라보니 하루가 조금 넓어졌다.',
    '마지막 한 줄은 다 쓰고도 한동안 덮지 않았다.',
    '창문을 열자 바람이 방 한쪽에 남은 말을 데려갔다.',
    '돌아오는 길에 나무의 그림자가 먼저 보였다.',
    '오늘은 마침표 뒤의 빈 곳이 마음에 들었다.',
    '오래된 종이에서는 책을 펼치던 날의 냄새가 났다.',
    '빗소리를 듣다 보니 읽던 문장을 다시 읽게 되었다.',
    '잊고 있던 문장이 평범한 날의 한가운데 떠올랐다.',
    '아무것도 적지 않은 줄도 책을 펼쳐 둔 시간이었다.',
    '펼친 책 위로 오후의 그늘이 한 장 더 얹혔다.',
    '한 문장을 옮겨 쓰고 나니 차를 마실 틈이 생겼다.',
  ];

  static CafeSentence daily(DateTime date) {
    final stamp =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    return CafeSentence(
      'cafe-daily-$stamp',
      '오늘의 문장',
      dailyLines[day(date) % dailyLines.length],
    );
  }

  static bool isDailyRecord(String id) =>
      RegExp(r'^cafe-daily-\d{4}-\d{2}-\d{2}(-\d+)?$').hasMatch(id);

  static const letters = [
    '오늘의 쪽지\n\n아무것도 끝내지 않아도 이 자리에 앉아 있어도 좋아요.\n창밖을 잠깐 바라보다가 마음에 남는 한 줄이 있다면 그때 노트를 펼쳐요.',
    '다시 펼친 자리\n\n오래 자리를 비워도 쓰던 쪽은 기다릴 수 있어요.\n지난 문장부터 천천히 읽어 보세요. 이어질 말은 서두르지 않아도 괜찮아요.',
    '평범한 날의 문장\n\n큰일이 없던 하루에도 적어 둘 장면은 있어요.\n차의 온도, 창가의 빛, 잠깐 웃었던 순간처럼 작은 것을 한 줄 남겨 보세요.',
    '남겨 둔 여백\n\n종이의 빈 곳에도 머물 수 있어요.\n내일의 내가 쉬어 갈 자리로 남겨 두어도 좋아요.',
  ];
  static String letter(DateTime date) =>
      letters[(day(date) ~/ 7) % letters.length];
}
