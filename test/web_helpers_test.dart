import 'package:flutter_test/flutter_test.dart';
import 'package:zynkup/core/widgets/hover_builder.dart';

void main() {
  test('club subtitle uses real data with a fallback', () {
    expect(clubSubtitle({'category': 'tech', 'member_count': 12}), 'Tech · 12 members');
    expect(clubSubtitle({'member_count': 1}), '1 member');
    expect(clubSubtitle({}), 'Campus Club');
  });

  test('event thumbnail reads image_urls from the API', () {
    expect(eventThumbnail({'image_urls': ['https://x/a.png']}), 'https://x/a.png');
    expect(eventThumbnail({'cover_url': 'https://x/c.png'}), 'https://x/c.png');
    expect(eventThumbnail({'image_urls': []}), isNull);
    expect(eventThumbnail(null), isNull);
  });
}
