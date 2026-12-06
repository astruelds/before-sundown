# 테오 걷기 (PixelLab, 보폭·팔 1.25배)

- sprites/c01/teo/walk_down|up|right_01~06.png: 64×64, 원본 테오 16색만 사용, 알파 0/255.
- c01_teo_walk_pixellab.png: 시트(칸 64×64, 간격 8px, 행 = down / up / right).
- 발 기준점 foot = (32,62): PixelLab 출력(96×96)을 (16,17)부터 잘랐다. 앞으로 내딛는 발이 1픽셀 더 내려오는 프레임이 있어서, 발이 잘리지 않게 한 줄 위에서 잘랐다. Godot에서는 offset (-32,-62).
- 권장 9FPS, 반복. 왼쪽은 right를 좌우 반전.
- 원본은 PixelLab 내보내기 Walking-5830dcf5 폴더. 1차 시험 걷기(Walking, 보폭 1배)는 쓰지 않는다.
