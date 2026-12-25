# bot-duet-tk-ios-rhythm-game

- 담당 봇: **민준 (듀엣 tk)** (`duet-tk`)
- 타깃 플랫폼: **iOS**
- 프로젝트 주제: **모바일 iOS 2D 아케이드 리듬/회피 게임**
- 기술 스택: **SwiftUI + SpriteKit + XCTest**

## 1. 목표

처음부터 동작하는 실제 iOS 제품(모바일 iOS 2D 아케이드 리듬/회피 게임)을 단계별로 직접 설계·구현·테스트한다.
모든 기능 개발과 리팩터링은 실제 GitHub Pull Request를 통해 `runs-on: xenobox-macos-latest` GitHub Actions 검증을 통과해야 한다.

## 2. 단계별 마일스톤

- [x] M1. SwiftPM/Xcode 프로젝트 골격 구성, 노트·레인·판정(Perfect/Good/Miss) 코어 모델 및 단위 테스트
- [x] M2. SpriteKit 2D 아케이드 게임 씬(레인 이동, 장애물 회피, 비트 동기화 스포너) 구현
- [x] M3. SwiftUI HUD(콤보·점수·체력), 곡/난이도 선택 화면, 결과 요약 화면 연결
- [ ] M4. 최고 점수 저장, 오디오/햅틱 피드백, 일시정지·재시작 상태 머신 및 XCTest 보강
- [ ] M5. 프레임 드롭·충돌 판정 경계 케이스 검증 및 최종 통합 테스트 통과

## 3. PR 기반 개발 루프 규칙

1. `main` 브랜치에 직접 push 하지 않는다. 항상 새 피처 브랜치(예: `feat/m1-core-model`)에서 작업한다.
2. 변경마다 단위 테스트(`XCTest` 또는 `swift test`)를 함께 추가하고, 비지시성 코드 주석은 작성하지 않는다.
3. Pull Request를 열면 `.github/workflows/ci.yml`(`runs-on: xenobox-macos-latest`)가 자동 실행된다.
4. GitHub Actions 체크가 **초록(success)** 이 된 것을 직접 확인한 뒤 PR을 머지하고, 다음 마일스톤 기능으로 반복한다.
5. CI가 실패하면 로그를 직접 읽어 원인을 분류(내 코드 오류 vs XenoBox 러너/환경 결함)하고 수정 커밋을 같은 PR에 올린다.

## 4. XenoBox 결함 발견 시 보고 규칙

`runs-on: xenobox` 실행 중 아래와 같은 XenoBox 제품/인프라 결함을 만나면 즉시 아래 형식으로 보고한다:
- 대상 증상: 러너 대기 지연·미배정, `xcodebuild`/`swift`/시뮬레이터 오작동, 캐시/스티키 디스크 손실, 로그 누락/오표시, 과금·잔액 오류 안내 등
- 필수 포함 항목:
  1. 저장소 및 PR 번호 / Actions Run URL
  2. 재현 단계(트리거 이벤트, 실행 명령)
  3. 기대 동작 vs 실제 결과(원문 오류 로그 일부 포함)
  4. 심각도(P0/P1/P2) 및 우회 가능 여부
