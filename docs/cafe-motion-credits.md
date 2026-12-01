# 카페 보행 데이터

ACCAD / The Ohio State University에서 공개한 Open Motion Project의 Male 1
BVH를 카페 아바타에 맞게 변형했다. [ACCAD Open Motion Project](https://accad.osu.edu/research/motion-lab/mocap-system-and-data) ·
[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)

- B3 Walk의 여러 걸음을 발 접촉 기준으로 맞춰 평균냈다. 발목 높이·각도,
  손목의 앞뒤 움직임, 골반의 높이·회전·좌우 움직임을 아바타 비율로 줄였다.
  발목이 돌아갈 때 신발 밑창이 앞뒤로 밀리지 않도록 회전 범위를 좁혔다.
- B1 StandToWalk와 B2 WalkToStand의 골반 전진 속도로 출발·정지
  곡선을 만들었다. 기존 경로의 이동 거리와 최고 속도에 맞게 정규화했다.
- B9 WalkToTurnLeft90과 B12 WalkTurnRight90의 회전 구간에서 어깨가
  골반보다 먼저 도는 각도와 좌우 이동량을 추출했다.
- 발의 앞뒤 이동과 지면 접촉, 앉기와 내려놓기, 경로 찾기는 앱의
  뼈 길이와 충돌 계산을 사용한다. 앱에는 위 항목의 보정된 수치가 들어간다.

원본 `Male1_bvh.zip`의 SHA-256은
`1cd26aeac2ee7f20e3c0fe5082e633201bb136a714ae8f684a4f34c4421f4627`이다.
Python 3과 NumPy로 아래 명령을 실행해 사용 중인 수치를 다시 얻을 수 있다.

```sh
python3 tool/derive_cafe_motion.py /path/to/Male1_bvh.zip > lib/cafe/cafe_recorded_samples.dart
dart format lib/cafe/cafe_recorded_samples.dart
```
