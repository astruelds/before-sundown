# -*- coding: utf-8 -*-
"""캐릭터별 세부 동작 작업표 PDF (A4, 인쇄용)"""
from reportlab.lib.pagesizes import A4
from reportlab.platypus import (SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle,
                                Image, PageBreak, KeepTogether)
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from PIL import Image as PI

pdfmetrics.registerFont(TTFont('KR', 'KR.ttf'))
pdfmetrics.registerFont(TTFont('KRB', 'KRB.ttf'))
from reportlab.lib.fonts import addMapping
addMapping('KR',0,0,'KR'); addMapping('KR',1,0,'KRB'); addMapping('KR',0,1,'KR'); addMapping('KR',1,1,'KRB')

INK = colors.HexColor('#1f2430'); MUTED = colors.HexColor('#6b7280'); LINE = colors.HexColor('#c9ccd3')
DONE_BG = colors.HexColor('#eef1f4'); HEAD_BG = colors.HexColor('#2b3245')
PRI_COL = {'데모': '#b4232f', '1부': '#c2620a', '2부': '#8a6d00', '3부': '#2f6b3a', '4부': '#2b5c8a', '있으면': '#6b7280', '완료': '#6b7280'}

H1 = ParagraphStyle('h1', fontName='KRB', fontSize=20, leading=26, textColor=INK, spaceAfter=4)
H2 = ParagraphStyle('h2', fontName='KRB', fontSize=14, leading=18, textColor=INK, spaceBefore=2, spaceAfter=2)
B = ParagraphStyle('b', fontName='KR', fontSize=11, leading=16, textColor=INK)
S = ParagraphStyle('s', fontName='KR', fontSize=9.5, leading=13, textColor=INK)
SM = ParagraphStyle('sm', fontName='KR', fontSize=9.5, leading=13, textColor=MUTED)
EN = ParagraphStyle('en', fontName='KR', fontSize=8.5, leading=11, textColor=colors.HexColor('#3d4556'))
TH = ParagraphStyle('th', fontName='KRB', fontSize=9.5, leading=12, textColor=colors.white)

# (이름, 썸네일, 쓰임, 상태 한 줄, [완료 동작], [(우선, 동작, 방향, 쓰임, 프롬프트)])
D8 = '8'; D5 = '5 (서 반전)'
CHARS = [
 ('주인공·동료', [
  ('테오', 'teo', '주인공. 8방향 38개 완성 (teo8 + teo8_v2_motions)', '거의 완료',
   ['walk·run·sprint', 'idle·idle_fight', '찌르기·방패치기·연환·올려베기·차기·던지기', 'dodge(구르기)', 'hurt·fall·get_up',
    'jump_run·jump_happy', 'pickup·drink·push·pull·crouch·prone', 'block·dig·pray', '사다리·밧줄 오르기', '앉기·앉았다 일어나기·기도하며 앉기', '크게 맞기·가리키며 말하기·누워 자기'],
   [('데모', '약초 바르기', D5, '상처 약초 0.8초 (2026-12-07 새 규칙)', 'standing in place, rubbing the left forearm with the right hand'),
    ('1부', '무기 바꾸기', D5, '퀵슬롯 7~9, 0.4초 (지금은 웅크리기 앞 프레임으로 대신)', 'reaching over the right shoulder and swinging the arm forward'),
    ('있으면', '살금살금 걷기', D8, '밤에 숨어 다니기 (지금은 walk 느리게)', 'sneaking slowly, crouched low, careful small steps'),
    ('있으면', '절뚝이기', D8, 'HP 낮을 때', 'limping walk, favoring the right leg')]),
  ('브람', 'bram', '할아버지 대장장이. 1장에서 다리를 다침. 싸우지 않음', '절반',
   ['Idle·Walking', 'Crouching·Getting_Up', 'Falling_Back_Death·Taking_Punch', '무릎 꿇기·앉아 쉬기·기도', '말하기·팔짱·어깨 두드리기·손 내밀기·몸 비틀기'],
   [('데모', '절뚝 걷기', D8, '1장 다친 뒤 모든 이동', 'limping walk, dragging the right leg slowly'),
    ('데모', '부축받아 걷기', '동·서', '1장 교회까지 테오가 부축 (테오 그림과 겹쳐 씀)', 'limping walk with the left arm raised over a shoulder'),
    ('데모', '빈손 대기·걷기', D8, '프롤로그(재앙 전) 빈손 브람', '(빈손 브람 캐릭터로 Idle / Walking)'),
    ('데모', '빈손 말하기·팔짱', '남·남동·동', '프롤로그', 'standing in place and talking, one hand raised'),
    ('1부', '망치질', D5, '대장간·맡기기 연출', 'hammering downward repeatedly with the right arm')]),
  ('발리 (개)', 'barley', '테오의 반 크기로 줄여 씀. 공격·뒷걸음 완성', '거의 완료',
   ['Idle(꼬리)·Walking·Running', '앉기·엎드리기', 'attack_ready·bark_low(짖기 돌진)', 'limp·head_push', '다쳐서 물러나기(걷기 거꾸로)'],
   [('데모', '낮게 으르렁 (경고)', D5, '망자 냄새 경고 자세', 'low crouch, head lowered, growling, body tense'),
    ('1부', '냄새 맡기 (제자리)', D5, '숨은 무덤 찾기 + 물어 오기의 "줍기"로도 씀', 'standing in place, lowering the head to the ground, sniffing, then raising the head'),
    ('1부', '물어 오기 = 조합 (새로 안 만듦)', D5, '걷기 → 냄새 맡기(머리 가장 낮은 프레임에서 물건이 입에 붙음) → 걷기로 돌아옴. 물건 그림은 입 위치에 따로 붙임', '(걷기 + 냄새 맡기 이어 붙이기)'),
    ('1부', '땅 긁기', D5, '파기 자리 짚기', 'digging the ground quickly with both front paws')]),
  ('잉크 (고양이)', 'ink', '2부 10장 합류. 싸우지 않음', '거의 완료',
   ['Idle·Walking·Running·Full_Sprint', 'Jump·Sitting', '엎드렸다 일어나기(거꾸로 = 엎드리기)', '하품·핥기·화내기·앞발 휘두르기'],
   [('2부', '웅크려 떨기', D5, '10장 나무 위 사건', 'crouched low, trembling, ears flat'),
    ('있으면', '천천히 눈 감기', '남', '눈만 고쳐 그림 (PixelLab 없이)', '(직접 수정)')]),
 ]),
 ('이야기 인물', [
  ('이장 하몬 (산 사람)', 'harmon', '프롤로그 하슬 이장', '완료',
   ['idle·walk·talk', 'staff_lift(지팡이 짚기)'],
   [('있으면', '편지 읽기', '남·남동', '프롤로그: 왕실 편지를 받고 얼굴이 어두워짐', 'holding a paper with both hands, reading, head slowly lowering')]),
  ('망자 하몬 (2장 보스)', 'harmon_undead', '지팡이 내려치기·휘두르기·종·물기·잡기, 타격 별 표시까지 완성', '거의 완료',
   ['idle·walk (+붉은 눈)', 'crouch·death', 'staff_slam·staff_sweep', 'bite(두 번)·grab', 'bell_ring', 'pickup_nostaff(동)'],
   [('데모', '지팡이 없는 걷기', D8, '지팡이를 놓친 뒤 주우러 감', '(지팡이 없는 몸으로 Walking)'),
    ('데모', '지팡이 줍기 (동 외 방향)', D5, '지금은 동쪽만', '(지팡이 없는 몸으로 줍기)'),
    ('있으면', '움찔 (맞기)', D5, '없으면 흰 번쩍임으로 대신', 'flinching backward, head jerking back')]),
 ]),
 ('하슬 마을 사람 (데모 1~2장) — 모두 공통 5개 + 특별 동작', [
  ('공통 (아래 10명 모두)', None, '프롤로그 수확제, 1장 피난 장면. 1장에서 일부는 망자가 됨', '남음',
   [],
   [('데모', '대기 idle', D8, '서 있기', 'standing idle, breathing'),
    ('데모', '걷기 walk', D8, '', 'walking'),
    ('데모', '말하기 talk', '남·남동·동', '대화창', 'standing in place and talking, one hand gesturing'),
    ('데모', '도망 run', D8, '1장 교회로 피난', 'running in panic, arms flailing'),
    ('데모', '겁먹고 웅크리기 cower', D5, '1장, 숨은 사람', 'crouching low, covering the head with both arms, trembling')]),
  ('마을 남자1', 'man1', '농부. 1장 농부 망자의 바탕', '남음', [],
   [('데모', '낫질', D5, '프롤로그 수확', 'swinging both arms low from side to side, harvesting'),
    ('데모', '몽둥이 내려치기', D5, '1장 마을 사람이 망자와 싸움', 'swinging both arms overhead and striking down')]),
  ('마을 남자2', 'man2', '이웃', '남음', [],
   [('데모', '문 두드리기', '북·북동', '1장 교회 문', 'knocking forward repeatedly with one fist')]),
  ('중년 남자', 'midman', '몸집 큰 이웃', '남음', [],
   [('데모', '짐 나르기 걷기', D8, '프롤로그 수확제 준비', 'walking with both arms raised to the shoulder, carrying weight')]),
  ('중년 여자', 'midwoman', '이웃', '남음', [],
   [('데모', '손짓해 부르기', D5, '1장 "이리 와!"', 'waving one arm toward the body, calling someone')]),
  ('젊은 여자', 'youngwoman', '1장 우는 망자의 바탕', '남음', [],
   [('데모', '울기', D5, '우는 망자 (망자 버전에서도 씀)', 'covering the face with both hands, shoulders shaking')]),
  ('젊은 여자2', 'woman2', '이웃', '남음', [],
   [('데모', '손 모아 기도', '남·남동·동', '교회 피난 뒤', 'standing, hands together in prayer, head bowed')]),
  ('마을 여자1', 'woman_v1', '이웃', '남음', [],
   [('데모', '손 흔들기', '남·남동·동', '프롤로그 인사', 'waving one hand above the head')]),
  ('마을 할아버지', 'grandpa', '4장 오크링 종지기로도 (색 바꾸기)', '남음', [],
   [('1부', '종 줄 당기기', '남·동', '4장 종지기', 'pulling down with both hands repeatedly, arms above the head'),
    ('1부', '건네기', D5, '첫 성수를 건넴', 'reaching one hand forward at chest height')]),
  ('마을 할머니', 'grandma', '빵집 할머니', '남음', [],
   [('데모', '건네기', D5, '빵을 건넴', 'reaching one hand forward at chest height'),
    ('있으면', '허리 펴기', '남', '', 'straightening the back slowly with hands on the lower back')]),
  ('마을 아이1', 'kid1', '2장 우물에 숨은 아이', '남음', [],
   [('데모', '위로 손 뻗기', '북·북동', '2장 우물에서 구출', 'reaching up with both arms'),
    ('데모', '웅크려 떨기', D5, '우물 속', 'sitting curled up, hugging the knees, trembling')]),
  ('마을 아이2', 'kid2', '프롤로그 뛰노는 아이', '남음', [],
   [('데모', '뛰놀기', D5, '프롤로그', 'skipping happily in place, arms swinging')]),
 ]),
 ('상점·마을 일꾼 — 공통: idle · walk · talk', [
  ('사제 → 목사님', 'priest', '하슬 교회 목사님(난이도 처음 안내), 9장 구출되는 목사님, 교회 성수', '남음', [],
   [('데모', '대기·걷기·말하기', '8 / 남·남동·동', '', 'standing idle / walking / talking with one hand gesturing'),
    ('데모', '서서 기도', '남·남동·동', '쉼터·교회', 'standing, hands together in prayer, head bowed'),
    ('데모', '축복', '남·남동·동', '"마음을 다잡는 기도"(난이도)', 'raising one hand forward, palm out, blessing'),
    ('1부', '건네기', D5, '성수 헌금', 'reaching one hand forward at chest height'),
    ('2부', '무릎 꿇고 앉아 있기', D5, '9장 수로에 갇힌 목사님', 'kneeling on the ground from the first frame, head bowed')]),
  ('떠돌이 상인 (행상)', 'peddler', '4장 오크링, 2부부터 노숙 야영지', '남음', [],
   [('1부', '대기·걷기·말하기', '8 / 남·남동·동', '', 'standing idle / walking / talking'),
    ('1부', '앉아 있기', D5, '야영지에 앉은 행상', 'sitting on the ground cross-legged from the first frame'),
    ('1부', '손 흔들기', D5, '부르기', 'waving one hand above the head')]),
  ('상점 주인', 'shopkeeper', '잡화점 / 대장간(무기점 겸) 주인으로 색 바꿔 씀', '남음', [],
   [('2부', '대기·걷기·말하기', '8 / 남·남동·동', '9장 리벤부터', 'standing idle / walking / talking'),
    ('2부', '건네기', D5, '사고팔기', 'reaching one hand forward at chest height'),
    ('2부', '손 비비기', '남·남동·동', '흥정', 'rubbing both hands together in front of the chest'),
    ('2부', '망치질', D5, '대장간 주인일 때', 'hammering downward repeatedly with the right arm')]),
  ('여관 주인', 'innkeeper', '9·11·15장 여관', '남음', [],
   [('2부', '대기·걷기·말하기', '8 / 남·남동·동', '', 'standing idle / walking / talking'),
    ('2부', '인사 (고개 숙이기)', '남·남동·동', '손님 맞기', 'bowing the head and upper body slightly'),
    ('2부', '건네기', D5, '', 'reaching one hand forward at chest height')]),
  ('역참 지기', 'station', '역마차 역참 (13-10)', '남음', [],
   [('1부', '대기·말하기', '8 / 남·남동·동', '', 'standing idle / talking'),
    ('1부', '가리키기', D5, '마차 쪽을 가리킴', 'pointing forward with one arm extended'),
    ('1부', '손 내밀기', D5, '삯 받기', 'holding one hand out forward, palm up')]),
  ('마부', 'coachman', '역마차 마부 (v2)', '거의 완료',
   ['seat_idle·seat_tiphat (앉아서)', 'stand_idle'],
   [('1부', '서서 말하기', '남·남동·동', '', 'standing in place and talking, one hand gesturing'),
    ('1부', '걷기', D8, '마차에서 내려 걸어 나옴', 'walking')]),
  ('말 (짐말)', 'horse', '역마차 말', '거의 완료',
   ['대기 (동·남동·남·북동·북)', '달리기 (동)', '숨참·땀 (동)'],
   [('1부', '걷기', '동 (서 반전)', '역참에서 천천히 출발·도착', 'walking slowly')]),
 ]),
 ('경비·기사 (2부~3부)', [
  ('경비병1 · 경비병2', 'guard1', '리벤·성채 경비. 11장 심문관의 병사로 색 바꿔 싸움', '남음', [],
   [('2부', '대기 (창 세움)·걷기', D8, '', 'standing guard idle / walking'),
    ('2부', '말하기', '남·남동·동', '', 'talking with one hand gesturing'),
    ('2부', '가로막기', D5, '길목 막기', 'holding both arms diagonally across the body, blocking'),
    ('3부', '찌르기', D5, '심문관의 병사', 'thrusting forward with both arms'),
    ('3부', '달리기·맞기·쓰러짐', D8, '', 'running / flinching / falling backward')]),
  ('기사 · 해의 기사', 'knight', '11장 해의 기사단. 기사 망자·병사 망자의 바탕 (붉은 눈 + 색 바꾸기)', '남음', [],
   [('3부', '대기·걷기·달리기', D8, '', 'standing idle / walking / running'),
    ('3부', '경례', '남·남동·동', '성채', 'raising the right fist to the chest, salute'),
    ('3부', '베기', D5, '', 'slashing forward diagonally with the right arm'),
    ('3부', '방패 막기·밀치기', D5, '', 'raising the left arm forward to block / pushing forward with the left arm'),
    ('3부', '맞기·쓰러짐', D5, '', 'flinching / falling backward')]),
  ('검은 기사 (12장 보스)', 'black_knight', '1.3배 크기. 2단계에서 보라 불길', '남음', [],
   [('3부', '대기·걷기', D8, '', 'heavy standing idle / slow heavy walking'),
    ('3부', '두 번 베기', D5, '큰 공격 (빈틈 2~3초)', 'slashing twice, right to left then left to right'),
    ('3부', '바닥 찍기', D5, '보라 불길 (불길은 따로 그림)', 'raising both arms high and striking the ground hard'),
    ('3부', '방패 자세', D5, '', 'crouching behind the raised left arm, braced'),
    ('3부', '포효 (2단계)', '남·동', '체력 50%', 'standing tall, arms spread, head thrown back'),
    ('3부', '맞기·쓰러짐', D5, '', 'staggering back / dropping to the knees then falling forward')]),
 ]),
]

NO_ART = [
 ('데모', '망자 몸 (농부 망자·우는 망자)', '마을 남자1·젊은 여자를 망자 색으로 바꾼 새 캐릭터 → 망자 공통: 흔들 대기, 느린 걷기(낮), 빠른 달리기(밤), 할퀴기, 잡고 물기, 맞기, 쓰러짐, 다시 일어나기(밤), 스러지기(낮)'),
 ('데모', '묘지의 옛 망자 (해골)', '망자 공통 + 방패 앞세우기는 5장 청동기 전사에서'),
 ('데모', '변이 들개', 'idle, walk, run, 달려들어 물기, 울부짖기, 맞기, 죽기'),
 ('1부', '핍 (14세)', 'idle, walk, run, hurt, downed, 약병 던지기, 약초 바르기, 웅크려 약초 캐기, 약초 찜질 만들기'),
 ('1부', '약탈자 (사람 적)', '마을 남자 바탕 재사용: 공격, 맞기, 죽기, 달아나기'),
 ('1부', '까마귀·박쥐, 물에 불은 망자, 청동기 전사(5장 보스)', 'character_motion_list.md 6·3·8절'),
 ('2부', '말콤, 늑대, 멧돼지, 쥐 떼, 산적, 수로의 망자(9장 보스)', 'character_motion_list.md'),
 ('3부', '세라, 오렐리아, 니나, 그레이브, 망령, 늪 것들, 늪의 파수꾼', 'character_motion_list.md'),
 ('4부', '모르베인, 에드릭, 엘레나, 구울, 직속 부하, 묘지기, 사제장, 칼렙', 'character_motion_list.md'),
]

def pri(p):
    return Paragraph(f'<font color="{PRI_COL[p]}"><b>{p}</b></font>', S)

def thumb(name, h=34*mm):
    if not name: return Spacer(1, 1)
    p = f'thumbs/{name}.png'; w, hh = PI.open(p).size
    return Image(p, width=h * w / hh, height=h)

def char_block(c):
    name, th, use, state, done, todo = c
    head_txt = [Paragraph(f'{name}', H2), Paragraph(use, SM),
                Paragraph(f'상태: <b>{state}</b> · 남은 동작 {len(todo)}개', S)]
    if done:
        head_txt.append(Spacer(1, 3))
        head_txt.append(Paragraph('<font color="#6b7280">완료:</font> ' + ' / '.join(done), SM))
    top = Table([[thumb(th), head_txt]], colWidths=[40*mm, 140*mm])
    top.setStyle(TableStyle([('VALIGN', (0, 0), (-1, -1), 'TOP'), ('LEFTPADDING', (0, 0), (-1, -1), 0)]))
    rows = [[Paragraph('', TH), Paragraph('단계', TH), Paragraph('동작', TH), Paragraph('방향', TH),
             Paragraph('쓰임', TH), Paragraph('PixelLab 동작 프롬프트 (동작만)', TH)]]
    for p, m, d, u, en in todo:
        rows.append(['□', pri(p), Paragraph(f'<b>{m}</b>', S), Paragraph(d, S), Paragraph(u, S), Paragraph(en, EN)])
    t = Table(rows, colWidths=[7*mm, 16*mm, 31*mm, 22*mm, 41*mm, 63*mm], repeatRows=1)
    t.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), HEAD_BG), ('FONTNAME', (0, 1), (0, -1), 'KR'), ('FONTSIZE', (0, 1), (0, -1), 13),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'), ('GRID', (0, 0), (-1, -1), 0.4, LINE),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor('#f7f8fa')]),
        ('TOPPADDING', (0, 0), (-1, -1), 4), ('BOTTOMPADDING', (0, 0), (-1, -1), 4)]))
    return [KeepTogether([top, Spacer(1, 3), t]), Spacer(1, 9)]

def footer(cv, doc):
    cv.saveState(); cv.setFont('KR', 8); cv.setFillColor(MUTED)
    cv.drawString(15*mm, 9*mm, '해 지기 전에 — 캐릭터 세부 동작 작업표 (2026-12-07)')
    cv.drawRightString(195*mm, 9*mm, f'{doc.page}'); cv.restoreState()

story = [Paragraph('캐릭터 세부 동작 작업표', H1),
         Paragraph('해 지기 전에 · PixelLab 캐릭터 29개 기준 · 2026-12-07', SM), Spacer(1, 8)]
# 요약
cnt = {}
for _, lst in CHARS:
    for c in lst:
        for t in c[5]: cnt[t[0]] = cnt.get(t[0], 0) + 1
summary = [[Paragraph('<b>단계</b>', S), Paragraph('<b>남은 동작 수</b>', S), Paragraph('<b>뜻</b>', S)]]
mean = {'데모': '프롤로그~2장 (하슬). 가장 먼저', '1부': '3~5장 (오크링, 역마차)', '2부': '6~10장 (버들목, 리벤 — 첫 상점·여관)',
        '3부': '11~13장 (회색 성채, 검은 기사)', '있으면': '없어도 다른 동작으로 대신할 수 있음'}
for k in ['데모', '1부', '2부', '3부', '있으면']:
    summary.append([pri(k), Paragraph(str(cnt.get(k, 0)), S), Paragraph(mean[k], S)])
st = Table(summary, colWidths=[22*mm, 30*mm, 128*mm])
st.setStyle(TableStyle([('GRID', (0, 0), (-1, -1), 0.4, LINE), ('BACKGROUND', (0, 0), (-1, 0), DONE_BG), ('VALIGN', (0, 0), (-1, -1), 'MIDDLE')]))
story += [st, Spacer(1, 3), Paragraph('마을 사람 공통 5개(대기·걷기·말하기·도망·웅크리기)는 한 번으로 셌다. 실제로는 하슬 마을 사람 10명마다 만들어야 하니 50번이다.', SM), Spacer(1, 10), Paragraph('만들 때 규칙', H2)]
for r in ['PixelLab 8 Directions, 생성 크기 64px (테오와 같음). 캔버스 96×96, 발 (48,79).',
          '방향 "8" = 8방향 모두. "5 (서 반전)" = 동·남동·남·북동·북만 만들고 서쪽 셋은 좌우 반전. 한 손이 정해진 동작도 무기·방패 보이기 규칙 덕분에 반전해도 됨.',
          '"남·남동·동" = 대화·연출에서만 쓰는 동작이라 세 방향이면 충분.',
          '프롬프트에는 <b>동작만</b> 쓴다. 장소·물건·이유는 쓰지 않는다. 손에 든 게 없게 끝에 empty hands, holding nothing.',
          '자세가 바뀌는 동작(앉기·무릎)은 "from the first frame"으로 처음부터 그 자세.',
          '뒷걸음·물러나기는 따로 만들지 않는다: <b>걷기를 거꾸로</b> 재생.',
          '망자·적은 바탕 인물을 <b>색 바꾸기 + 붉은 눈</b>으로 새 캐릭터를 만들고 그 위에 동작을 만든다 (예: 마을 남자1 → 농부 망자).',
          '서 있는 대화 인물의 idle·walk·talk은 가장 먼저, 특별 동작은 그 장을 만들 때.']:
    story.append(Paragraph('• ' + r, B))
story.append(PageBreak())

for sec, lst in CHARS:
    story.append(Paragraph(sec, H1)); story.append(Spacer(1, 4))
    for c in lst: story += char_block(c)
    story.append(PageBreak())

story.append(Paragraph('아직 바탕 그림이 없는 캐릭터', H1))
story.append(Paragraph('먼저 PixelLab에서 캐릭터(8방향 회전)를 만든 뒤 동작을 만든다. 자세한 동작은 docs/character_motion_list.md.', SM))
story.append(Spacer(1, 6))
rows = [[Paragraph('', TH), Paragraph('단계', TH), Paragraph('캐릭터', TH), Paragraph('필요한 동작', TH)]]
for p, n, m in NO_ART:
    rows.append(['□', pri(p), Paragraph(f'<b>{n}</b>', S), Paragraph(m, S)])
t = Table(rows, colWidths=[7*mm, 16*mm, 55*mm, 102*mm])
t.setStyle(TableStyle([('BACKGROUND', (0, 0), (-1, 0), HEAD_BG), ('GRID', (0, 0), (-1, -1), 0.4, LINE),
                       ('FONTNAME', (0, 1), (0, -1), 'KR'), ('FONTSIZE', (0, 1), (0, -1), 13), ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
                       ('TOPPADDING', (0, 0), (-1, -1), 5), ('BOTTOMPADDING', (0, 0), (-1, -1), 5)]))
story.append(t)

doc = SimpleDocTemplate('캐릭터_세부동작_작업표.pdf', pagesize=A4, leftMargin=15*mm, rightMargin=15*mm,
                        topMargin=14*mm, bottomMargin=15*mm, title='캐릭터 세부 동작 작업표')
doc.build(story, onFirstPage=footer, onLaterPages=footer)
print(cnt)
