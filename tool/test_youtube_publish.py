import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from datetime import datetime, timedelta, timezone

import youtube_publish as publish


class PublishMetadataTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.series = Path(self.temp.name)
        self.video = self.series / 'sample.mp4'
        self.video.write_bytes(b'verified example')
        (self.series / 'verification.json').write_text(json.dumps({
            'episodes': [{'file': self.video.name, 'sha256': hashlib.sha256(self.video.read_bytes()).hexdigest()}]
        }))
        (self.series / 'youtube-shorts-upload-info.txt').write_text('''시리즈 등록 정보

01편 〈제목〉
영상 파일 sample.mp4 · 45초

제목
샘플 영상 | 필사

설명란
원문과 감상을 담은 영상입니다.

#필사

고정 댓글
오늘의 질문
https://creativecommons.org/licenses/by/3.0/

스튜디오 태그
필사, 고전, 쓰는인간

썸네일 · 2초
''')

    def tearDown(self):
        self.temp.cleanup()

    def test_private_default_preserves_registration(self):
        episode, = publish.load_series(self.series)
        self.assertEqual(episode.tags, ['필사', '고전', '쓰는인간'])
        body = publish.metadata(episode, None, False, True)
        self.assertEqual(body['status']['privacyStatus'], 'private')
        self.assertNotIn('publishAt', body['status'])
        self.assertNotIn('https://', body['snippet']['description'])
        self.assertTrue(body['status']['containsSyntheticMedia'])

    def test_scheduled_video_includes_license_link(self):
        episode, = publish.load_series(self.series)
        when = publish.publish_time((datetime.now(timezone.utc) + timedelta(days=1)).isoformat())
        body = publish.metadata(episode, when, False, True)
        self.assertEqual(body['status']['privacyStatus'], 'private')
        self.assertEqual(body['status']['publishAt'], when)
        self.assertIn('https://creativecommons.org/licenses/by/3.0/', body['snippet']['description'])

    def test_changed_video_is_rejected(self):
        self.video.write_bytes(b'changed after verification')
        with self.assertRaises(ValueError):
            publish.load_series(self.series)

    def test_past_or_naive_schedule_is_rejected(self):
        with self.assertRaises(ValueError):
            publish.publish_time('2020-01-01T07:00:00+09:00')
        with self.assertRaises(ValueError):
            publish.publish_time('2099-01-01T07:00:00')


if __name__ == '__main__':
    unittest.main()
