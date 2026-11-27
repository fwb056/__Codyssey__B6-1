Project digital_drawer {
  database_type: 'MySQL'
  Note: '개인 지식 및 북마크 아카이브 (디지털 서랍장) ERD'
}

Table users {
  user_id int [pk, increment]
  email varchar(100) [not null, unique]
  nickname varchar(50) [not null]
  grade varchar(20) [not null, default: 'FREE', note: 'FREE, PRO']
  created_at datetime [not null, default: `CURRENT_TIMESTAMP`]
}

Table drawers {
  drawer_id int [pk, increment]
  user_id int [not null, ref: > users.user_id]
  drawer_name varchar(60) [not null]
  description varchar(255)
  is_public tinyint(1) [not null, default: 0, note: '0: 비공개, 1: 공개']
  created_at datetime [not null, default: `CURRENT_TIMESTAMP`]

  indexes {
    (user_id, drawer_name) [unique, name: 'uq_user_drawer_name']
  }
}

Table items {
  item_id int [pk, increment]
  drawer_id int [not null, ref: > drawers.drawer_id]
  title varchar(150) [not null]
  url varchar(500) [not null]
  content_type varchar(20) [not null, default: 'ARTICLE', note: 'ARTICLE, VIDEO, DOCS, BOOK']
  status varchar(20) [not null, default: 'UNREAD', note: 'UNREAD, READING, DONE']
  rating tinyint [note: '1~5점 평점']
  saved_at datetime [not null, default: `CURRENT_TIMESTAMP`]

  indexes {
    (drawer_id, status, saved_at) [name: 'idx_items_drawer_status_saved']
  }
}

Table notes {
  note_id int [pk, increment]
  item_id int [not null, ref: > items.item_id]
  memo text [not null]
  highlight_quote varchar(300)
  created_at datetime [not null, default: `CURRENT_TIMESTAMP`]
}

Table reminders {
  reminder_id int [pk, increment]
  item_id int [not null, ref: > items.item_id]
  remind_at datetime [not null]
  is_completed tinyint(1) [not null, default: 0, note: '0: 미완료, 1: 완료']
  created_at datetime [not null, default: `CURRENT_TIMESTAMP`]
}