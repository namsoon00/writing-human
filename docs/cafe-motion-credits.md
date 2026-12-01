# 카페 보행 데이터

ACCAD / The Ohio State University에서 공개한 Open Motion Project의 Male 1
BVH를 카페 아바타에 맞게 변형했다. [ACCAD Open Motion Project](https://accad.osu.edu/research/motion-lab/mocap-system-and-data) ·
[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)

- B3 Walk에서 왼발과 오른발의 디딤 구간과 공중 궤적을 따로 맞춰 평균냈다.
  발을 지면에서 떼는 시점은 각 보행 주기의 약 59%와 60%다. 양발의 발목 높이와
  기울기, 공중에서 앞으로 나가는 거리를 따로 저장한다. 손목과 골반 움직임도
  아바타 크기에 맞춘다.
- B1 StandToWalk와 B2 WalkToStand의 골반 전진 속도로 출발·정지
  곡선을 만들었다. 기존 경로의 이동 거리와 최고 속도에 맞게 정규화했다.
- B9 WalkToTurnLeft90과 B12 WalkTurnRight90의 회전 구간에서 어깨가
  골반보다 먼저 도는 각도와 좌우 이동량을 추출했다.
- 발이 바닥에 닿은 동안은 위치를 고정하고, 공중에서는 촬영 궤적을 같은
  보폭에 맞춘다. 가속의 최고점을 줄이고 처음과 끝의 속도를 0으로 맞춘다.
  체중은 양발이 지지하는 구간에서 넘기며, 무릎은 발목과 골반 위치로 푼다.
  경로와 지면 접촉은 앱의 뼈 길이와 충돌 계산을 따른다.

원본 `Male1_bvh.zip`의 SHA-256은
`1cd26aeac2ee7f20e3c0fe5082e633201bb136a714ae8f684a4f34c4421f4627`이다.
Python 3과 NumPy로 아래 명령을 실행해 사용 중인 수치를 다시 얻을 수 있다.

```sh
python3 tool/derive_cafe_motion.py /path/to/Male1_bvh.zip > lib/cafe/cafe_recorded_samples.dart
dart format lib/cafe/cafe_recorded_samples.dart
```
