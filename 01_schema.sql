-- =================================================================
-- 디지털 서랍장 (Personal Knowledge & Bookmark Archive) 스키마
-- DBMS: MySQL 8.0 (InnoDB, utf8mb4)
-- =================================================================

-- 재실행 편의를 위해 자식 테이블부터 역순 삭제
DROP TABLE IF EXISTS reminders;
DROP TABLE IF EXISTS notes;
DROP TABLE IF EXISTS items;
DROP TABLE IF EXISTS drawers;
DROP TABLE IF EXISTS users;

-- 1. 회원 테이블 (부모)
CREATE TABLE users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,               -- MySQL 전용: AUTO_INCREMENT
    email       VARCHAR(100) NOT NULL UNIQUE,                 -- 제약조건: NOT NULL, UNIQUE
    nickname    VARCHAR(50)  NOT NULL,
    grade       VARCHAR(20)  NOT NULL DEFAULT 'FREE',         -- 'FREE', 'PRO'
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP -- MySQL 전용: DATETIME
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. 서랍장(카테고리) 테이블 (users와 1:N)
CREATE TABLE drawers (
    drawer_id   INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT          NOT NULL,
    drawer_name VARCHAR(60)  NOT NULL,
    description VARCHAR(255) NULL,
    is_public   TINYINT(1)   NOT NULL DEFAULT 0,              -- 0: 비공개, 1: 공개
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_drawers_user
        FOREIGN KEY (user_id) REFERENCES users (user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_user_drawer_name UNIQUE (user_id, drawer_name) -- 동일 유저 내 중복 서랍명 방지
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. 저장 아이템 테이블 (drawers와 1:N)
CREATE TABLE items (
    item_id      INT AUTO_INCREMENT PRIMARY KEY,
    drawer_id    INT          NOT NULL,
    title        VARCHAR(150) NOT NULL,
    url          VARCHAR(500) NOT NULL,
    content_type VARCHAR(20)  NOT NULL DEFAULT 'ARTICLE',     -- 'ARTICLE', 'VIDEO', 'DOCS', 'BOOK'
    status       VARCHAR(20)  NOT NULL DEFAULT 'UNREAD',      -- 'UNREAD', 'READING', 'DONE'
    rating       TINYINT      NULL,                           -- 1~5점 평점 (미평가 시 NULL)
    saved_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_items_drawer
        FOREIGN KEY (drawer_id) REFERENCES drawers (drawer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_items_rating CHECK (rating BETWEEN 1 AND 5) -- MySQL 8.0.16+ CHECK 제약조건
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. 메모/하이라이트 테이블 (items와 1:N)
CREATE TABLE notes (
    note_id         INT AUTO_INCREMENT PRIMARY KEY,
    item_id         INT          NOT NULL,
    memo            TEXT         NOT NULL,
    highlight_quote VARCHAR(300) NULL,
    created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_notes_item
        FOREIGN KEY (item_id) REFERENCES items (item_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 5. 리마인더 알림 테이블 (items와 1:N)
CREATE TABLE reminders (
    reminder_id  INT AUTO_INCREMENT PRIMARY KEY,
    item_id      INT      NOT NULL,
    remind_at    DATETIME NOT NULL,
    is_completed TINYINT(1) NOT NULL DEFAULT 0,               -- 0: 미완료, 1: 완료
    created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_reminders_item
        FOREIGN KEY (item_id) REFERENCES items (item_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;