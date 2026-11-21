# Описание дизайна программного обеспечения

Для веб-приложения BudgetTrack (Трекер Бюджета)

Версия 0.3

Подготовил(а) Баяк А. И.

БГУИР, ФКСиС, кафедра ЭВМ

15.11.2026

## История изменений

| Name | Date | Reason For Changes | Version |
|------|------|--------------------|---------|
| Баяк А. И. | 09.11.2026 | Создание первоначальной версии документа | 0.1 |
| Баяк А. И. | 15.11.2026 | Корректировка приоритетов и плана итераций после первого раунда согласования с заказчиком | 0.2 |
| Баяк А. И. | 15.11.2026 | Добавление дизайна функции экспорта в Excel (REQ-FUNC-012) и обновление плана итераций после второго раунда | 0.3 |

---

## 1. Введение

### 1.1 Назначение документа

SDD описывает, **КАК** система BudgetTrack реализует требования SRS. Документ предназначен для разработчика, тестировщика, заказчика и преподавателя.

### 1.2 Область применения

**Проектируемая система:** BudgetTrack (Трекер Бюджета), версия MVP 0.3.

Веб-приложение для персонального учёта доходов и расходов, анализа трат до уровня конкретных продуктов, контроля месячных лимитов. Серверная часть на Java (Spring Boot) предоставляет REST API, клиент работает в браузере. Данные хранятся в PostgreSQL.

**Не входит в MVP 0.3:** интеграция с банковскими API, мультивалютность, семейный бюджет, нативные мобильные приложения, AI-рекомендации. Push-уведомления (REQ-FUNC-008), цели накопления (REQ-FUNC-009) и учёт доходов по источникам (REQ-FUNC-010) перенесены на последующие этапы по результатам первого раунда согласования.

**Добавлено во втором раунде:** экспорт истории транзакций в Excel (REQ-FUNC-012) — реализуется junior-разработчиком в Спринте 4.

### 1.3 Определения и сокращения

| Term | Definition |
|------|------------|
| ADR | Architectural Decision Record |
| API | Application Programming Interface |
| SDD | Software Design Document |
| CRUD | Create, Read, Update, Delete |
| DTO | Data Transfer Object |
| JPA | Jakarta Persistence API |
| SRS | Software Requirements Specification |
| REST | Representational State Transfer |
| UI | User Interface |
| PWA | Progressive Web App |
| XLSX | XML-based spreadsheet format (Microsoft Excel) |
| MVP | Minimum Viable Product |

### 1.4 Ссылки

| Название | Версия | Расположение |
|----------|--------|--------------|
| Спецификация требований BudgetTrack | 0.3 | srs/srs-template.md |
| Шаблон SDD | — | sdd/sdd-template.md |
| Шаблон ADR | — | adr/adr-template.md |

---

## 2. Обзор дизайна

### 2.1 Задачи стейкхолдеров

| Стейкхолдер | Основные задачи | Представления |
|-------------|-----------------|---------------|
| Заказчик | Простота учёта, контроль бюджета, аналитика, экспорт отчётов | 001, 005, 007 |
| Разработчик | Простая структура, тестируемость | 002, 003, 010, 011 |
| Тестировщик | Предсказуемое поведение, трассируемость | 005, 006, приложение А |
| Оператор | Установка, настройка, бэкап | 012, 013 |
| Безопасность | Защита паролей, изоляция данных | 005, 009, 004 |

### 2.2 Точки зрения

- **2.2.1 Контекст** — границы системы: пользователь, PostgreSQL, Web Push API.
- **2.2.2 Композиция** — слои: контроллеры, сервисы, репозитории, домен, security, scheduler, config, export.
- **2.2.3 Логическое** — классы: User, Category, Transaction, Product, BudgetLimit, SavingsGoal, RecurringExpense, Notification, ExportRequest.
- **2.2.4 Физическое** — один сервер приложений + PostgreSQL.
- **2.2.5 Структура** — пакеты web, service, repository, domain, security, config, scheduler, export.
- **2.2.6 Зависимости** — web → service → repository, обратные запрещены.
- **2.2.7 Информация** — таблицы БД.
- **2.2.8 Интерфейс** — REST API.
- **2.2.9 Взаимодействие** — сценарии.
- **2.2.10 Алгоритм** — агрегация, расчёт лимитов, генерация XLSX.
- **2.2.11 Динамика состояний** — авторизация, статусы лимитов.
- **2.2.12 Параллелизм** — транзакции, идемпотентность.
- **2.2.13 Паттерны** — слоистая архитектура, Repository, DTO, DI.
- **2.2.14 Развёртывание** — Spring Boot + PostgreSQL, Docker Compose.
- **2.2.15 Ресурсы** — пул БД, потоки Tomcat, память JVM.

---

## 3. Проектные представления

### 001-context

**Title:** Контекст системы

BudgetTrack — «чёрный ящик»:
- **Пользователь** — регистрация, категории, записи, лимиты, аналитика, экспорт в Excel (HTTPS).
- **PostgreSQL** — хранение данных (JDBC).
- **Web Push API** — канал уведомлений. *Реализация отложена.*
- **Оператор** — установка, бэкап.

### 002-composition

**Title:** Слои серверной части

1. **Web:** AuthController, CategoryController, TransactionController, LimitController, RecurringExpenseController, ExportController.
2. **Service:** CategoryService, TransactionService, LimitService, CalculatorService, RecurringExpenseService, ExportService.
3. **Repository:** Spring Data JPA интерфейсы.
4. **Domain:** JPA-сущности.
5. **Security:** SecurityConfig, UserDetailsService (JWT).
6. **Scheduler:** RecurringExpenseScheduler.
7. **Export:** генерация XLSX через Apache POI.
8. **Config:** CORS, Jackson.

Направление вызовов: Web → Service → Repository → БД.

### 003-logical

**Title:** Сущности предметной области

- **User** — имя, email, хэш пароля.
- **Category** — название, тип (доход/расход), цвет; принадлежит User.
- **Transaction** — сумма, тип, ссылка на Category, ссылка на Product (опционально), дата/время авто, комментарий.
- **Product** — название, ссылка на Category.
- **BudgetLimit** — ссылка на Category, месячный лимит, порог 80%.
- **SavingsGoal** — *отложено.*
- **RecurringExpense** — сумма, Category, правило повторения, next_run_date, active.
- **Notification** — *отложено.*
- **ExportRequest** (DTO) — startDate, endDate, categoryId (опционально).

### 004-information

**Title:** Схема базы данных PostgreSQL

Таблицы: users, categories, transactions, products, budget_limits, recurring_expenses, savings_goals (*отложено*), notifications (*отложено*).

Индексы: transactions(user_id, created_at), transactions(category_id), products(user_id, name), recurring_expenses(user_id, active, next_run_date).

Ограничения: email уникален без учёта регистра; amount > 0; каскадное удаление по user_id.

### 005-interface

**Title:** REST API endpoints

| Метод | Маршрут | Назначение |
|-------|---------|------------|
| POST | /api/auth/register | Регистрация |
| POST | /api/auth/login | Вход |
| GET/POST/PUT/DELETE | /api/categories | CRUD категорий |
| GET/POST | /api/transactions | Список и добавление |
| GET/PUT/DELETE | /api/transactions/{id} | Работа с записью |
| GET/POST/PUT/DELETE | /api/limits | Лимиты |
| GET | /api/limits/progress | Прогресс по лимитам |
| GET | /api/calculator | Агрегация по продуктам |
| GET/POST/PUT/DELETE | /api/recurring | Повторяющиеся расходы |
| GET | /api/transactions/export | **Экспорт истории транзакций в XLSX (параметры: startDate, endDate, categoryId)** |

Правила: 401 — неавторизован; 403 — чужой ресурс; 404 — нет; 400 — ошибка ввода.

### 006-interaction

**Title:** Добавление записи о расходе

1. POST /api/transactions с телом {categoryId, amount, productName, note}.
2. Контроллер валидирует. Ошибки — 400.
3. TransactionService.create: ищет/создаёт Product по названию (case-insensitive). *Автодополнение отложено — только ручной ввод.*
4. В одной транзакции: создаёт Transaction, обновляет прогресс лимита.
5. LimitService: при ≥80% — запись уведомления; при ≥100% — запись о превышении.
6. COMMIT → 201.

**Title:** Экспорт истории транзакций в Excel

1. GET /api/transactions/export?startDate=...&endDate=...&categoryId=...
2. Контроллер валидирует параметры.
3. ExportService запрашивает TransactionRepository по фильтрам (с обязательной изоляцией по userId).
4. Apache POI создаёт Workbook, заполняет строки данными с колонками: «Дата», «Категория», «Продукт», «Сумма», «Комментарий».
5. Возвращается файл с MIME-типом `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` и заголовком `Content-Disposition: attachment`.

### 007-algorithm

**Title:** Калькулятор с агрегацией по продуктам

```sql
SELECT c.name AS category_name, c.id AS category_id,
       SUM(t.amount) AS category_total,
       p.name AS product_name, p.id AS product_id,
       SUM(CASE WHEN p.id IS NOT NULL THEN t.amount ELSE 0 END) AS product_total
FROM transactions t
JOIN categories c ON c.id = t.category_id
LEFT JOIN products p ON p.id = t.product_id
WHERE t.user_id = :userId AND t.type = 'EXPENSE'
  AND t.created_at BETWEEN :startDate AND :endDate
GROUP BY c.id, c.name, p.id, p.name
ORDER BY category_total DESC, product_total DESC;
**Title:** Генерация отчёта в формате XLSX (Apache POI)

1. Создание экземпляра `XSSFWorkbook` и листа «Транзакции».
2. Формирование строки заголовков: `Дата | Категория | Продукт | Сумма | Комментарий`.
3. Потоковая или построчная запись отфильтрованных сущностей `Transaction` (при отсутствии продукта или комментария подставляется пустая строка).
4. Автоподбор ширины столбцов и запись книги в `ByteArrayOutputStream`.

### 008-state

**Title:** Состояния

- **Пользователь:** неавторизован / авторизован.
- **Лимит:** норма (<80%) / предупреждение (≥80% и <100%) / превышен (≥100%).
- **Повторяющийся расход:** активен / неактивен.
- **Цель накопления:** *отложено.*

### 009-concurrency

**Title:** Параллельный доступ

- Пулы потоков, сервисы stateless.
- `@Transactional` на всех операциях изменения; `@Transactional(readOnly = true)` на операциях чтения и экспорта в Excel.
- Идемпотентность recurring: `next_run_date` обновляется в той же транзакции.
- Изоляция: все запросы (включая выборку для экспорта) фильтруются по `user_id`.

### 010-patterns

**Title:** Паттерны

Слоистая архитектура, REST, Repository (Spring Data JPA), Service Layer, DTO, Dependency Injection, Scheduled Tasks, Observer/Event для уведомлений.

### 011-dependency

**Title:** Зависимости пакетов

`web` → `service` → `repository`; `web` → `export` → `repository`; все → `domain`. `domain` не зависит ни от чего. Проверка через ArchUnit.

### 012-deployment

**Title:** Развёртывание

Docker Compose: контейнер `app` (Spring Boot, Java 17) + `postgres:16`. Обратный прокси с HTTPS. `pg_dump` по расписанию. Переменные окружения в `.env`. Миграции Flyway при старте.

### 013-resources

**Title:** Ресурсы

- HikariCP: до 10 соединений.
- Tomcat: до 50 потоков.
- JVM: 512 МБ heap (достаточно для генерации XLSX-отчётов до 10 000 строк).
- Планировщик: recurring — раз в сутки в 00:05.

---

## 4. Решения

### 001-rest-api-spring-boot

**Title:** REST API на Spring Boot

Выбран вариант **«Spring Boot REST + SPA»**, потому что он даёт гибкость адаптивного UI, возможность в будущем добавить PWA с push-уведомлениями и легко масштабируется до мобильного приложения.

**More Information:** Полный документ: `adr/0001-rest-api-spring-boot.md`. Реализует требования REQ-INT-001 … REQ-INT-004, REQ-INT-010.

### 002-postgresql

**Title:** Использование PostgreSQL для хранения данных

Выбран вариант **«PostgreSQL 16» с миграциями Flyway**, потому что он обеспечивает целостность данных, производительность запросов агрегации и имеет бесплатную лицензию.

**More Information:** Полный документ: `adr/0002-postgresql.md`. Реализует требования REQ-INT-011, REQ-FUNC-006, REQ-REL-001.

### 003-web-push-notifications

**Title:** Push-уведомления через Web Push API

Выбран вариант **«Web Push API»**, потому что он бесплатен, не требует внешних сервисов, работает в браузере и даёт мгновенные уведомления. Email/SMS отложены на будущее. *Реализация отложена на последующий этап по результатам первого раунда согласования.*

**More Information:** Полный документ: `adr/0003-web-push-notifications.md`. Реализует требования REQ-FUNC-005, REQ-FUNC-008.

### 004-jwt-authentication

**Title:** Аутентификация на основе JWT

Выбран вариант **«JWT»**, потому что он естественно сочетается с REST API, не требует хранения сессии на сервере и удобен для будущего мобильного приложения.

**More Information:** Полный документ: `adr/0004-jwt-authentication.md`. Реализует требования REQ-FUNC-001, REQ-SEC-001, REQ-SEC-003.

### 005-scheduled-tasks

**Title:** Фоновые задачи через Spring Scheduler

Выбран вариант **«Spring @Scheduled»**, потому что он встроен в Spring Boot, не требует дополнительных зависимостей и достаточен для учебной нагрузки. *Напоминания отложены на последующий этап.*

**More Information:** Полный документ: `adr/0005-scheduled-tasks.md`. Реализует требования REQ-FUNC-007, REQ-FUNC-008.

### 006-excel-export-apache-poi

**Title:** Генерация Excel-отчётов на стороне сервера через Apache POI

Выбран вариант **«Apache POI (XSSFWorkbook)»**, потому что он позволяет формировать нативные файлы `.xlsx` с фильтрацией на стороне БД без нагрузки на браузер клиента и легко изолируется в отдельный модуль для параллельной разработки junior-разработчиком.

**More Information:** Полный документ: `adr/0006-excel-export-apache-poi.md`. Реализует требование REQ-FUNC-012.

---

## 5. Приложения

### Приложение А. Трассируемость требований SRS к представлениям

| Требования SRS | Представления | Решения |
|----------------|---------------|---------|
| REQ-INT-001 … 004 | 005-interface, 002-composition | 001 |
| REQ-INT-010, 011 | 005-interface, 004-information | 001, 002 |
| REQ-FUNC-001 | 005-interface, 008-state | 004 |
| REQ-FUNC-002, 003 | 002-composition, 005-interface, 003-logical | 001 |
| REQ-FUNC-004 (упрощён) | 003-logical, 006-interaction, 004-information | 002 |
| REQ-FUNC-005 | 008-state, 006-interaction, 005-interface | 003 |
| REQ-FUNC-006 | 007-algorithm, 004-information | 002 |
| REQ-FUNC-007 | 013-resources, 009-concurrency, 008-state | 005 |
| REQ-FUNC-008 | 013-resources, 009-concurrency, 008-state | 003, 005 — *отложено* |
| REQ-FUNC-009 | 003-logical, 005-interface | 001 — *отложено* |
| REQ-FUNC-010 | 003-logical, 005-interface | 001 — *отложено* |
| REQ-FUNC-011 | 009-concurrency, 005-interface | 004 |
| REQ-FUNC-012 | 002-composition, 005-interface, 006-interaction, 007-algorithm | 006 |
| REQ-PERF-001 | 013-resources, 007-algorithm | 002 |
| REQ-SEC-001 … 003 | 005-interface, 004-information | 004 |
| REQ-REL-001, 002 | 006-interaction, 009-concurrency | 002, 005 |
| REQ-AVAIL-001 | 012-deployment | 002 |
| REQ-OBS-001 | 013-resources | — |
| REQ-COMP-001, 002 | 005-interface, 004-information | 002 |
| REQ-INST, BUILD, PORT | 012-deployment | 001, 002 |
| REQ-MAINT, REUSE | 010-patterns, 011-dependency | 001 |

### Приложение Б. Итоговый план итераций (после второго раунда)

| ID | Feature | Priority | Оценка, нед. | Итерация | Исполнитель |
|----|---------|----------|--------------|----------|-------------|
| REQ-FUNC-001 | Регистрация и аутентификация | 10 | 1.5 | Спринт 1 (2 нед.) | Основной разработчик |
| REQ-FUNC-002 | Управление категориями | 10 | 1.0 | Спринт 1 (2 нед.) | Основной разработчик |
| REQ-FUNC-011 | Изоляция данных и безопасность API | 10 | 1.5 | Спринт 1 (2 нед.) | Основной разработчик |
| REQ-FUNC-003 | Добавление записей о доходах и расходах | 10 | 1.0 | Спринт 2 (2 нед.) | Основной разработчик |
| REQ-FUNC-005 | Установка месячных лимитов (80%/100%) | 10 | 1.5 | Спринт 2 (2 нед.) | Основной разработчик |
| REQ-FUNC-006 | Калькулятор расходов с агрегацией | 20 | 2.0 | Спринт 3 (2 нед.) | Основной разработчик |
| REQ-FUNC-007 | Шаблоны повторяющихся расходов | 30 | 1.5 | Спринт 3 (2 нед.) | Основной разработчик |
| REQ-FUNC-004 | Детализация транзакций (ручной ввод) | 30 | 0.5 | Спринт 3 (2 нед.) | Основной разработчик |
| REQ-FUNC-012 | Экспорт истории транзакций в Excel (XLSX) | 10 | 1.5 | Спринт 4 (2 нед.) | Junior-разработчик |
| REQ-FUNC-008 | Push-уведомления о лимитах | 50 | 1.0 | Отложено | — |
| REQ-FUNC-009 | Цели накопления с прогресс-баром | 50 | 1.0 | Отложено | — |
| REQ-FUNC-010 | Учёт доходов по источникам | 40 | 0.5 | Отложено | — |

**Срок и бюджет:** Общий срок разработки сохранён без сдвига дедлайна за счёт параллелизации задач и привлечения junior-разработчика на 2 недели в Спринте 4 (+600 BYN). Итоговый бюджет проекта составляет **7 000 BYN**. Push-уведомления, цели накопления и учёт доходов по источникам перенесены на последующие этапы.

### Приложение В. Глоссарий предметной области

| Термин | Описание |
|--------|----------|
| Запись (Transaction) | Факт дохода/расхода с суммой, категорией, датой и комментарием |
| Продукт (Product) | Конкретный товар в рамках категории |
| Лимит (Budget Limit) | Максимальная сумма расходов по категории за месяц |
| Порог предупреждения | 80% лимита |
| Повторяющийся расход | Шаблон регулярной траты |
| Агрегация | Суммирование трат по уникальным продуктам за период |
| Экспорт (XLSX Export) | Выгрузка отфильтрованной истории транзакций в файл Microsoft Excel |
| Цель накопления | *Отложено* |
