> 이 프로젝트는 [Dev1an/Trackpad-Drummer](https://github.com/Dev1an/Trackpad-Drummer)를 포크해서 개선한 버전입니다.

# Magic Drumpad

맥의 트랙패드를 MIDI 드럼 패드로 쓰는 앱입니다. 트랙패드를 두드리면 GarageBand 같은 음악 앱으로 드럼 연주가 전달됩니다.

<img src="Art/drumpad-window.png" width="480" alt="8칸으로 나눈 Magic Drumpad 창">

## 원본에서 달라진 점

- Apple Silicon(M 시리즈)에서 Rosetta 없이 실행됩니다.
- 3칸 고정이던 패드를 3, 4, 6, 8, 12, 16칸 중에서 고를 수 있습니다.
- 패드마다 원하는 드럼 소리(MIDI 35~81번)를 지정할 수 있습니다.
- 칸 수와 소리 배치를 슬롯 5개에 나눠 저장합니다.
- 자주 쓰는 기능을 창 위쪽 아이콘으로 모았습니다.
- MIDI 출력이 기본으로 켜져 있습니다.
- 앱 아이콘을 새로 그렸습니다.

## 설치

Apple Silicon(M 시리즈) Mac과 macOS 12 이상이 필요합니다.

1. [릴리즈 페이지](https://github.com/greenoceanplanet/Trackpad-Drummer/releases/latest)에서 `Magic-Drumpad-1.3.zip`을 내려받아 압축을 풉니다.
2. `Magic Drumpad.app`을 응용 프로그램 폴더로 옮기고 실행합니다.
3. Apple의 공증을 받지 않은 앱이라 처음에는 실행이 막힙니다. **시스템 설정 > 개인정보 보호 및 보안**에서 **그래도 열기**를 누르면 실행됩니다.

## GarageBand에서 쓰기

1. Magic Drumpad를 실행합니다.
2. GarageBand에서 **MIDI(소프트웨어 악기)** 트랙을 만들고 라이브러리에서 드럼 키트를 고릅니다.
3. 그 트랙을 선택한 상태로 Magic Drumpad 창으로 돌아와 트랙패드를 두드립니다.

손가락이 닿는 면적이 넓을수록 소리가 커집니다.

## 조작

| 하고 싶은 일 | 방법 |
|---|---|
| 슬롯 바꾸기 | 창 위쪽의 1~5 또는 `⌘1`~`⌘5` |
| 칸 수 바꾸기 | 격자 아이콘 |
| 패드 소리 바꾸기 | 패드를 우클릭 |
| 연주 중 마우스 고정 | 자물쇠 아이콘, 해제는 `esc` |
| 설정 열기 | 톱니바퀴 아이콘 또는 `⌘,` |

바꾼 내용은 선택한 슬롯에 바로 저장됩니다. 두 손가락으로 동시에 치면 우클릭으로 인식될 수 있으니 연주할 때는 마우스를 고정하세요.

## 빌드

빌드하려면 Xcode와 [CocoaPods](https://cocoapods.org)가 필요합니다.

```sh
pod install
xcodebuild -workspace "Magic Drumpad.xcworkspace" -scheme "Magic Drumpad" \
  -configuration Release -derivedDataPath build -destination 'generic/platform=macOS' \
  ARCHS=arm64 CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  ENABLE_HARDENED_RUNTIME=NO build
```

완성된 앱은 `build/Build/Products/Release/Magic Drumpad.app`에 생깁니다. 직접 빌드한 Mac에서 쓰기 위한 임시 서명이 적용됩니다.

## 라이선스

[MIT License](License). 원저작자는 Damiaan Dufaux입니다.
