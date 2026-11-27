# 🗂️ 디지털 서랍장 (Digital Drawer) — 관계형 데이터베이스 설계 및 SQL 실습

개인 지식·북마크 아카이브 서비스를 주제로 **데이터 모델링(PK/FK, 1:N 관계, 제약조건)부터 샘플 데이터 적재, 실무형 SQL 쿼리 15종 작성 및 인덱스 실행 계획 검증**까지 백엔드 프레임워크 없이 순수 SQL로 구현한 프로젝트입니다.

---

## 1. 기술 스택 및 실행 환경
* **DBMS:** MySQL 8.0 (`InnoDB`, `utf8mb4`)
* **인프라:** Docker & Docker Compose
* **SQL 클라이언트:** MySQL CLI / DBeaver

---

## 2. 디렉토리 구조
```text
digital-drawer-db/
├── docker-compose.yml   # 로컬 MySQL 8.0 컨테이너 실행 설정
├── 01_schema.sql        # 5개 테이블 스키마 생성 스크립트 (PK/FK, UNIQUE, CHECK, NOT NULL)
├── 02_seed.sql          # 테이블당 10~15행 초기 샘플 데이터 적재 스크립트
├── 03_queries.sql       # 핵심 SQL 쿼리 15개 + 복합 인덱스 및 EXPLAIN 검증
├── results/             # 쿼리 1~15 실행 결과 캡처 및 텍스트 로그
├── erd.png              # 데이터베이스 ERD 다이어그램
└── README.md            # 프로젝트 개요 및 실행 가이드
```

---

## 3. 데이터 모델링 설계 (5개 테이블, 1:N 관계 4개)

| 테이블명 | 역할 | 주요 컬럼 (PK / FK / 제약조건) | 관계 |
| :--- | :--- | :--- | :--- |
| `users` | 회원 정보 | `user_id` (PK), `email` (UNIQUE, NOT NULL), `grade` | 최상위 부모 테이블 |
| `drawers` | 서랍장(카테고리) | `drawer_id` (PK), `user_id` (FK), `(user_id, drawer_name)` (UNIQUE) | `users` 1 : N `drawers` |
| `items` | 저장 콘텐츠 | `item_id` (PK), `drawer_id` (FK), `rating` (CHECK 1~5) | `drawers` 1 : N `items` |
| `notes` | 메모 및 하이라이트 | `note_id` (PK), `item_id` (FK, ON DELETE CASCADE) | `items` 1 : N `notes` |
| `reminders` | 다시 읽기 알림 | `reminder_id` (PK), `item_id` (FK, ON DELETE CASCADE) | `items` 1 : N `reminders` |

* **무결성 정책 분리:** 상위 계층(`users → drawers → items`)은 실수로 인한 연쇄 데이터 유실을 막기 위해 `ON DELETE RESTRICT`를 적용하고, 하위 종속 데이터(`items → notes`, `items → reminders`)는 부모 콘텐츠 삭제 시 함께 정리되도록 `ON DELETE CASCADE`를 적용했습니다.

---

## 4. 빠른 실행 및 재현 방법

```bash
# 1. MySQL 8.0 컨테이너 실행
docker compose up -d

# 2. 스키마 생성 및 샘플 데이터 순차 적재
docker exec -i -e MYSQL_PWD=rootpassword mysql-drawer mysql -uroot digital_drawer < 01_schema.sql
docker exec -i -e MYSQL_PWD=rootpassword mysql-drawer mysql -uroot digital_drawer < 02_seed.sql

# 3. 핵심 쿼리 15개 실행 및 결과 텍스트 저장
docker exec -i -e MYSQL_PWD=rootpassword mysql-drawer mysql -uroot --table -v digital_drawer < 03_queries.sql > results/all_results.txt
```

---

## 5. 핵심 학습 정리 (과제 목표 회고)
* **엑셀과 RDB의 차이:** 단일 시트에 중복 데이터를 나열하는 엑셀과 달리, 엔티티별로 테이블을 분리하고 PK/FK로 연결함으로써 데이터 중복과 갱신 이상(Anomaly)을 방지합니다.
* **JOIN과 GROUP BY:** `INNER JOIN`으로 연결된 다중 테이블 데이터를 통합하고, `LEFT JOIN`으로 하위 데이터(메모/알림)가 없는 미등록 항목까지 누락 없이 추출했습니다.
* **인덱스 설계:** `drawer_id`와 `status`로 필터링 후 `saved_at`으로 정렬하는 조회 패턴에 맞춰 복합 인덱스(`idx_items_drawer_status_saved`)를 생성하고 `EXPLAIN`으로 실행 계획을 검증했습니다.