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



---

## 6. 설계 상세 근거 (정규화 · 타입 · PK/FK · 조인 성능)

### ① 정규화 원칙 및 엑셀 대비 장점
* **제1~3정규형(1NF~3NF) 준수:** 모든 컬럼은 원자값(1NF)을 가지며, 복합 키에 대한 부분 함수 종속을 제거(2NF)하고, 회원 등급이나 서랍장 설명 같은 이행적 함수 종속을 별도 테이블(`users`, `drawers`)로 분리(3NF)했습니다.
* **엑셀 저장 시 문제 사례 비교:** 엑셀 단일 시트에 `[회원 이메일 | 닉네임 | 서랍장명 | 아이템 제목 | 메모]`를 한 줄씩 저장하면, 회원이 닉네임을 바꿀 때 수십 행을 모두 수정해야 하는 **갱신 이상**과, 아이템이 아직 없는 새 서랍장을 등록할 수 없는 **삽입 이상**이 발생합니다.

### ② 컬럼 타입 및 제약조건 선정 근거
* **문자열 길이 기준:** `email`은 RFC 표준 실사용 길이를 고려해 `VARCHAR(100)`, `title`은 웹 페이지 메타 타이틀 길이를 수용하도록 `VARCHAR(150)`, `url`은 쿼리 파라미터 포함 주소를 위해 `VARCHAR(500)`으로 지정했습니다.
* **PK vs FK 운영 차이:** `PK(user_id 등)`는 엔티티의 고유 식별자로 클러스터형 인덱스가 자동 생성되어 `NULL`과 중복이 원천 차단됩니다. 반면 `FK(drawers.user_id 등)`는 참조 무결성을 강제하며, 본 스키마에서는 상위 계층 유실 방지를 위해 `ON DELETE RESTRICT`를, 하위 종속 메모/알림 정리를 위해 `ON DELETE CASCADE`를 분리 적용했습니다.
* **FK 도메인 예시:** `drawers.user_id`는 `users.user_id`(현재 시드 기준 `1~10`) 값만 허용하며, 존재하지 않는 `user_id = 999` 입력 시 `ERROR 1452 (23000): Cannot add or update a child row`로 차단됩니다.

### ③ 대량 데이터 환경에서의 조인 성능 고려
* `INNER JOIN`은 양쪽 테이블에 모두 매칭되는 행만 남기므로 옵티마이저가 행 수가 적은 드라이빙 테이블을 자유롭게 선택해 빠르게 조인할 수 있습니다. 반면 `LEFT JOIN`은 왼쪽 테이블의 모든 행을 보존해야 하므로 조인 순서가 고정되며, 데이터가 수백만 건 이상일 경우 조인 키(`FK`)에 인덱스가 없으면 풀 테이블 스캔 비용이 급증합니다.

---

## 7. 대표 복잡 쿼리 단계별 로직 분해

### ① 3중 테이블 조인 (`쿼리 6`: 특정 회원의 전체 저장 목록 조회)
1. **입력 단계:** `items`(15행), `drawers`(12행), `users`(10행) 테이블을 `drawer_id`와 `user_id` PK/FK 기준으로 `INNER JOIN`하여 논리적 통합 뷰를 구성합니다.
2. **중간 필터 단계:** `WHERE u.nickname = '코딩하는민수'` 조건으로 대상 회원의 행만 선별합니다.
3. **출력 단계:** `ORDER BY i.saved_at DESC`로 최신 저장순 정렬 후 필요한 6개 컬럼만 투영하여 반환합니다.

### ② 스칼라 서브쿼리 비교 (`쿼리 12`: 전체 평균 평점 초과 콘텐츠 추출)
1. **내부 서브쿼리 단계:** `SELECT AVG(rating) FROM items WHERE rating IS NOT NULL`이 먼저 실행되어 미평가(`NULL`) 3건을 제외한 12건의 평균 평점(`4.17`)을 단일 스칼라 값으로 계산합니다.
2. **외부 필터 단계:** 메인 쿼리가 각 행의 `rating`을 `4.17`과 비교해 초과하는 5점짜리 콘텐츠만 필터링합니다.
3. **출력 단계:** 평점 내림차순 및 `item_id` 오름차순으로 정렬해 출력합니다.

---

## 8. 트러블슈팅 및 회고 (난관과 해결 기록)

1. **`02_seed.sql` 단독 재실행 시 중복 키 및 FK 충돌 문제:** 초기 쿼리 테스트(`UPDATE`/`DELETE`) 후 샘플 데이터를 복구하기 위해 `02_seed.sql`만 다시 실행했다가 `email` 컬럼의 `UNIQUE` 제약조건 위반(`Duplicate entry`)과 `AUTO_INCREMENT` 번호 밀림 현상을 겪었습니다. 이를 해결하기 위해 `01_schema.sql` 상단에 자식 테이블 역순 `DROP TABLE IF EXISTS`를 배치하고, `01_schema.sql → 02_seed.sql` 순차 재적재 루틴으로 초기화 절차를 표준화했습니다.
2. **미평가 아이템(`rating IS NULL`)으로 인한 집계 왜곡 방지:** 초기 설계 시 평점 기본값을 `0`으로 두려 했으나, 아직 읽지 않은(`UNREAD`) 항목이 `0점`으로 계산되어 콘텐츠 유형별 평균 평점(`AVG`)을 왜곡하는 문제가 있었습니다. 평점 미입력 상태를 `NULL`로 허용하고 `CHECK (rating BETWEEN 1 AND 5)` 제약을 추가하여, `COUNT(*)`는 전체 개수를 세고 `AVG(rating)`는 평가된 항목만 정확히 평균 내도록 개선했습니다.
3. **제출 스크립트 중단 및 증빙 누락 점검:** 첫 제출 시 `03_queries.sql`의 마지막 인덱스 생성 구문이 일부 잘리고 `results/` 실행 로그가 빠진 것을 확인했습니다. 스크립트 끝부분을 복구한 뒤 `mysql --table -v` 옵션으로 전체 쿼리 실행 결과(`results/all_results.txt`)와 `EXPLAIN` 출력 로그를 추출해 재현 가능성을 검증했습니다.