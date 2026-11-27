-- =================================================================
-- 디지털 서랍장 핵심 SQL 쿼리 15선 (03_queries.sql)
-- DBMS: MySQL 8.0
-- 구성: 기본 조회(4) + 조인(4) + 집계(3) + 서브쿼리(1) + 수정/삭제(2) + 인덱스(1) = 총 15개
-- =================================================================

-- -----------------------------------------------------------------
-- [1] 기본 조회 (WHERE, ORDER BY, LIMIT 포함 - 4개)
-- -----------------------------------------------------------------

-- [쿼리 1] PRO 등급 회원을 가입일 최신순으로 조회한다.
SELECT user_id, email, nickname, grade, created_at
FROM users
WHERE grade = 'PRO'
ORDER BY created_at DESC;

-- [쿼리 2] 외부에 공개(is_public = 1) 설정된 서랍장 목록을 이름 오름차순으로 조회한다.
SELECT drawer_id, user_id, drawer_name, description
FROM drawers
WHERE is_public = 1
ORDER BY drawer_name ASC;

-- [쿼리 3] 아직 읽지 않은(UNREAD) 상태의 저장 아이템을 오래된 저장순으로 조회한다.
SELECT item_id, drawer_id, title, content_type, saved_at
FROM items
WHERE status = 'UNREAD'
ORDER BY saved_at ASC;

-- [쿼리 4] 평점이 4점 이상인 우수 콘텐츠 중 최근에 저장된 상위 5개를 조회한다.
SELECT item_id, title, content_type, rating, saved_at
FROM items
WHERE rating >= 4
ORDER BY rating DESC, saved_at DESC
LIMIT 5;


-- -----------------------------------------------------------------
-- [2] 조인 조회 (INNER JOIN 2개 이상, LEFT JOIN 1개 이상 포함 - 4개)
-- -----------------------------------------------------------------

-- [쿼리 5 - INNER JOIN] 각 서랍장의 소유자 닉네임과 서랍장 이름, 공개 여부를 함께 조회한다.
SELECT u.nickname, u.grade, d.drawer_name, d.is_public
FROM drawers d
INNER JOIN users u ON d.user_id = u.user_id
ORDER BY u.user_id ASC, d.drawer_id ASC;

-- [쿼리 6 - INNER JOIN 3중 조인] '코딩하는민수' 회원이 저장한 모든 콘텐츠 제목과 소속 서랍장, 상태를 조회한다.
SELECT u.nickname, d.drawer_name, i.title, i.content_type, i.status, i.rating
FROM items i
INNER JOIN drawers d ON i.drawer_id = d.drawer_id
INNER JOIN users u ON d.user_id = u.user_id
WHERE u.nickname = '코딩하는민수'
ORDER BY i.saved_at DESC;

-- [쿼리 7 - LEFT JOIN] 모든 저장 아이템의 메모와 하이라이트를 조회하되, 메모가 없는 아이템도 누락 없이 표시한다.
SELECT i.item_id, i.title, i.status, n.note_id, n.memo, n.highlight_quote
FROM items i
LEFT JOIN notes n ON i.item_id = n.item_id
ORDER BY i.item_id ASC;

-- [쿼리 8 - LEFT JOIN] 알림(reminder)이 한 번도 설정되지 않은 저장 아이템만 골라 조회한다.
SELECT i.item_id, i.title, i.content_type, i.status
FROM items i
LEFT JOIN reminders r ON i.item_id = r.item_id
WHERE r.reminder_id IS NULL
ORDER BY i.item_id ASC;


-- -----------------------------------------------------------------
-- [3] 집계 및 그룹화 (COUNT, SUM, AVG 중 2개 이상 + GROUP BY - 3개)
-- -----------------------------------------------------------------

-- [쿼리 9 - COUNT, GROUP BY] 콘텐츠 유형(ARTICLE, DOCS, VIDEO, BOOK)별 저장 개수와 평균 평점을 집계한다.
SELECT
    content_type,
    COUNT(*) AS item_count,
    ROUND(AVG(rating), 2) AS avg_rating -- MySQL 전용: ROUND 함수로 소수점 둘째 자리 반올림
FROM items
GROUP BY content_type
ORDER BY item_count DESC;

-- [쿼리 10 - COUNT, SUM, GROUP BY] 회원별 보유 서랍장 수와 공개 서랍장 합계를 집계한다.
SELECT
    u.user_id,
    u.nickname,
    COUNT(d.drawer_id) AS total_drawers,
    SUM(CASE WHEN d.is_public = 1 THEN 1 ELSE 0 END) AS public_drawers
FROM users u
LEFT JOIN drawers d ON u.user_id = d.user_id
GROUP BY u.user_id, u.nickname
ORDER BY total_drawers DESC, u.user_id ASC;

-- [쿼리 11 - COUNT, AVG, HAVING] 저장 아이템이 2개 이상인 서랍장의 아이템 개수와 평균 평점을 조회한다.
SELECT
    d.drawer_id,
    d.drawer_name,
    COUNT(i.item_id) AS item_count,
    ROUND(AVG(i.rating), 2) AS avg_rating
FROM drawers d
INNER JOIN items i ON d.drawer_id = i.drawer_id
GROUP BY d.drawer_id, d.drawer_name
HAVING COUNT(i.item_id) >= 2
ORDER BY avg_rating DESC;


-- -----------------------------------------------------------------
-- [4] 서브쿼리 (1개)
-- -----------------------------------------------------------------

-- [쿼리 12 - 서브쿼리] 전체 평가된 아이템의 평균 평점보다 높은 평점을 받은 아이템 목록을 조회한다.
SELECT item_id, title, content_type, rating
FROM items
WHERE rating > (
    SELECT AVG(rating)
    FROM items
    WHERE rating IS NOT NULL
)
ORDER BY rating DESC, item_id ASC;


-- -----------------------------------------------------------------
-- [5] 데이터 수정 및 삭제 (UPDATE, DELETE - 2개)
-- -----------------------------------------------------------------

-- [쿼리 13 - UPDATE] 8번 아이템('프로그래머스 SQL 고득점 Kit 오답노트')을 완독(DONE) 처리하고 평점 5점을 부여한다.
UPDATE items
SET status = 'DONE',
    rating = 5
WHERE item_id = 8;

-- 수정 결과 확인용 조회 (제출 캡처 시 함께 포함 권장)
SELECT item_id, title, status, rating FROM items WHERE item_id = 8;

-- [쿼리 14 - DELETE] 이미 완료 처리(is_completed = 1)된 알림 중 '2026-11-10' 이전에 설정된 오래된 알림을 삭제한다.
DELETE FROM reminders
WHERE is_completed = 1
  AND remind_at < '2026-11-10 00:00:00';

-- 삭제 결과 확인용 조회
SELECT reminder_id, item_id, remind_at, is_completed FROM reminders ORDER BY remind_at ASC;


-- -----------------------------------------------------------------
-- [6] 인덱스 생성 및 실행 계획 확인 (1개)
-- -----------------------------------------------------------------

-- [쿼리 15 - INDEX] 사용자별 서랍장 내 콘텐츠의 읽기 상태(status) 필터링 및 최신 저장순(saved_at) 조회 성능을 높이기 위해 복합 인덱