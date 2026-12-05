# HTML 뷰어 런타임, 인쇄 규격 및 품질 검수 (Runtime & QA)

포스코 페이퍼 보고서 HTML은 **인터넷·CDN 없이 사내망·로컬 파일(`file://`)·이메일 첨부 환경에서 단독 실행**되어야 하며, 화면 발표(슬라이드 보기), 문서 검토(연속 스크롤 보기), A4 가로 PDF 출력의 3가지 사용 방식을 모두 지원한다.

---

## 1. 단일 파일 HTML 뷰어 기능 요구사항

[assets/template.html](../assets/template.html)에 기본 구현되어 있으며, 보고서 생성 시 아래 기능을 유지한다.

1. **고정 A4 가로 캔버스 스케일링 (`1040 × 720`)**:
   - 슬라이드 보기 모드(기본)에서는 `.stage`가 뷰포트 중앙에 배치되고, JS가 `Math.min((vw - padX) / 1040, (vh - padY) / 720)`로 `--deck-scale`을 실시간 계산해 어떤 해상도에서도 레이아웃이 깨지지 않게 비율 유지 스케일링한다.
2. **슬라이드 보기 ↔ 연속 보기(Paper Mode) 전환**:
   - `V` 키 또는 하단 툴바의 `연속보기` 버튼으로 `body.mode-paper` 전환을 지원한다.
3. **키보드·마우스·터치 탐색**:
   - `ArrowRight` / `PageDown` / `Space`: 다음 슬라이드
   - `ArrowLeft` / `PageUp`: 이전 슬라이드
   - `Home` / `End`: 첫 슬라이드 / 마지막 슬라이드
   - `F` 전체화면, `G` 목차 오버레이, `V` 연속보기 전환, `Escape` 닫기
   - 모바일 가로 스와이프(`45px` 임계치) 및 해시 URL(`#slide-N`) 지원
4. **표지 목차 및 본문↔첨부 상호 이동**:
   - 표지 목차 클릭 이동(`data-goto`) 및 본문↔첨부 점프(`.jump-btn`, `.return-btn`) 지원.
5. **공유 SVG 심볼 안전 배치**:
   - 표지·헤더 배경의 `<defs>`와 `<symbol>`은 반드시 `<body>` 최상단(모든 `.slide` 바깥)에 두어 `display: none` 비활성 슬라이드 전환 및 PDF 인쇄에서도 그라데이션이 깨지지 않게 한다. 각 슬라이드에서는 `viewBox="0 0 ..."`과 `<use width height>`로 참조한다.

---

## 2. A4 가로 인쇄 / PDF 저장 규격 (`@media print`)

```css
@page {
  size: 1040px 720px; /* 포스코 PPTX A4 가로 실측 판형 27.52 × 19.05 cm와 1:1 일치 */
  margin: 0;
}

@media print {
  * {
    -webkit-print-color-adjust: exact !important;
    print-color-adjust: exact !important;
  }
  html, body, body.mode-paper {
    width: 1040px !important;
    height: auto !important;
    background: #ffffff !important;
    margin: 0 !important;
    padding: 0 !important;
    overflow: visible !important;
  }
  .toolbar, .overview-modal, .jump-btn, .return-btn {
    display: none !important;
  }
  .stage, .deck {
    position: static !important;
    display: block !important;
    transform: none !important;
    width: 1040px !important;
    height: auto !important;
    padding: 0 !important;
  }
  .slide, .slide-inner {
    position: relative !important;
    display: block !important;
    width: 1040px !important;
    height: 720px !important;
    transform: none !important;
    margin: 0 !important;
    overflow: hidden !important;
  }
  .slide {
    break-after: page;
    page-break-after: always;
    break-inside: avoid;
  }
  .slide:last-child {
    break-after: auto;
    page-break-after: auto;
  }
}
```

---

## 3. 생성 후 최종 품질 검수 체크리스트 (14항목 QA)

HTML을 완성한 뒤 반드시 아래 14개 항목을 점검한다. 브라우저 렌더링 도구가 있으면 실제 화면 캡처와 PDF 출력까지 직접 눈으로 확인하고, 도구가 없으면 코드 수준 검증과 미검증 범위를 정직하게 알린다.

### 레이아웃·시각·타이포그래피 검증
1. **오픈 텍스트 우선 & 여백(약 30%)·구도 균형**: 본문 슬라이드당 표가 0~1개 이내이며, 단순 개요·목적·일정 흐름·체크리스트 등이 불필요한 박스나 표에 갇히지 않고 약 30% 여백과 안정적 구도(그래프 左·해석 右, 행·열 정렬)를 유지한다.
2. **표 선 최소화 & 숫자 우측 정렬**: 모든 표의 **좌측·우측 외곽선이 없고**, 기본 표에 **내부 세로선이 없다**(.posco-table--vlines 예외 시에도 좌우 외곽선 없음). 본문 숫자 셀은 오른쪽 맞춤(`.num`, `tabular-nums`)이 적용되어 있다.
3. **자간 축소 1줄 맞춤 (어색한 줄바꿈 제거)**: 제목·헤드라인·불릿·표 셀·체크리스트에서 끝 1~2어절만 혼자 다음 줄로 떨어진 줄이 없는지 확인하고, 자간 축소(`.tight`~`.tight-max`, `-0.06em` 한도) 또는 군더더기 어구 압축으로 1줄 마감한다.
4. **무넘침(Overflow Zero)**: 모든 `.slide-inner` 및 `.slide-body`가 `scrollHeight <= clientHeight + 1`, `scrollWidth <= clientWidth + 1`을 만족한다.
5. **바닥글 무충돌**: 본문 최하단 요소와 바닥글(`.posco-footer`) 사이 최소 `8px` 이상 간격이 확보되어 겹치지 않는다.
6. **상단 배너·표지 풀블리드 및 1줄 대제목**: `Unlimited-SVG` 공유 `<symbol>`이 화면·PDF 모두에서 여백 띠 없이 꽉 차며, `.posco-header h1`이 1줄을 넘지 않는다.
7. **직각 테두리·실선/점선 의미 & 한글 줄바꿈**: `border`가 있는 모든 박스의 `border-radius`가 `0px`(그림자·3D 금지)이고, 실선(확정)과 점선(예정·보조)이 일관되며 `word-break: keep-all`이 적용되어 있다.
8. **색상 대비 및 CI 3색 절제**: 원색 남발 없이 POSCO CI 계열 3색 위계를 지키고, 흰 배경 위 저대비 텍스트 없이 배너 흰 대제목과 코발트 블루 강조(`#0033CC`)가 선명하다.

### 문안·논리·기능 검증 (Macro / Micro 교정)
9. **수평·수직 논리 & FIR 정합성**: 각 장의 주제(제목)와 결론(헤드라인 1~2줄)이 구분되고, 헤드라인만 이어 읽어도 전체 흐름이 통하며, Fact만 나열된 자료는 첨부로 분리되어 있다.
10. **간결문·정확성·Micro 교정 (`100 - 1 = 0`)**: 두문(`다음과 같이 ~`), 중복어, 모호한 형용사·부사, 불필요한 `~할/~수/~있는/~것/~의`, 수동/이중부정, 오탈자·띄어쓰기, 용어 혼용(`과제`/`프로젝트` 등)이 없다.
11. **사실·계획·수치 정합성**: 원문의 수치·단위·`%`/`%p`·기간·조건·확실성(`안/예정/검토`)이 보존되고, 표·본문·요약 간 수치가 일치하며 임의로 지어낸 숫자나 실적이 없다.
12. **쪽번호 정합성**: 표지 포함 시 표지는 쪽번호 없음·본문 `1/N`, 표지 생략 단기 보고는 1쪽부터 `1/N`이 연속 일치한다.
13. **탐색·인쇄 동작**: JS 구문 오류가 없고, `←`/`→`, `V` 연속보기, `G` 목차, 목차/첨부 점프, A4 가로 PDF 인쇄(툴바·버튼 숨김)가 정상 작동한다.
14. **오프라인 단독 실행**: SVG 네임스페이스(`http://www.w3.org/2000/svg`) 외 외부 URL이 전혀 없어 오프라인 사내망에서도 동일하게 열린다.
