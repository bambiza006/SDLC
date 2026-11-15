# Описание дизайна программного обеспечения

Для веб-приложения BudgetTrack (Трекер Бюджета)

Версия 0.2

Подготовил(а) Баяк А. И.

БГУИР, ФКСиС, кафедра ЭВМ

15.11.2026

## История изменений

| Name | Date | Reason For Changes | Version |
|------|------|--------------------|---------|
| Баяк А. И. | 09.11.2026 | Создание первоначальной версии документа | 0.1 |
| Баяк А. И. | 15.11.2026 | Корректировка приоритетов и плана итераций после первого раунда согласования с заказчиком | 0.2 |

---

## 1. Введение

### 1.1 Назначение документа

SDD описывает, **КАК** система BudgetTrack реализует требования SRS. Документ предназначен для разработчика, тестировщика, заказчика и преподавателя.

### 1.2 Область применения

**Проектируемая система:** BudgetTrack (Трекер Бюджета), версия MVP 0.2.

Веб-приложение для персонального учёта доходов и расходов, анализа трат до уровня конкретных продуктов, контроля месячных лимитов. Серверная часть на Java (Spring Boot) предоставляет REST API, клиент работает в браузере. Данные хранятся в PostgreSQL.

**Не входит в MVP 0.2:** интеграция с банковскими API, мультивалютность, семейный бюджет, нативные мобильные приложения, AI-рекомендации. Push-уведомления (REQ-FUNC-008), цели накопления (REQ-FUNC-009) и учёт доходов по источникам (REQ-FUNC-010) перенесены на последующие этапы по результатам первого раунда согласования.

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

### 1.4 Ссылки

| Название | Версия | Расположение |
|----------|--------|--------------|
| Спецификация требований BudgetTrack | 0.2 | srs/srs-template.md |
| Шаблон SDD | — | sdd/sdd-template.md |
| Шаблон ADR | — | adr/adr-template.md |

---

## 2. Обзор дизайна

### 2.1 Задачи стейкхолдеров

| Стейкхолдер | Основные задачи | Представления |
|-------------|-----------------|---------------|
| Заказчик | Простота учёта, контроль бюджета, аналитика | 001, 005, 007 |
| Разработчик | Простая структура, тестируемость | 002, 003, 010, 011 |
| Тестировщик | Предсказуемое поведение, трассируемость | 005, 006, приложение А |
| Оператор | Установка, настройка, бэкап | 012, 013 |
| Безопасность | Защита паролей, изоляция данных | 005, 009, 004 |

### 2.2 Точки зрения

- **2.2.1 Контекст** — границы системы: пользователь, PostgreSQL, Web Push API.
- **2.2.2 Композиция** — слои: контроллеры, сервисы, репозитории, домен, security, scheduler, config.
- **2.2.3 Логическое** — классы: User, Category, Transaction, Product, BudgetLimit, SavingsGoal, RecurringExpense, Notification.
- **2.2.4 Физическое** — один сервер приложений + PostgreSQL.
- **2.2.5 Структура** — пакеты web, service, repository, domain, security, config, scheduler.
- **2.2.6 Зависимости** — web → service → repository, обратные запрещены.
- **2.2.7 Информация** — таблицы БД.
- **2.2.8 Интерфейс** — REST API.
- **2.2.9 Взаимодействие** — сценарии.
- **2.2.10 Алгоритм** — агрегация, расчёт лимитов.
- **2.2.11 Динамика состояний** — авторизация, статусы лимитов.
- **2.2.12 Параллелизм** — транзакции, идемпотентность.
- **2.2.13 Паттерны** — слоистая архитектура, Repository, DTO, DI.
- **2.2.14 Развёртывание** — Spring Boot + PostgreSQL, Docker Compose.
- **2.2.15 Ресурсы** — пул БД, потоки Tomcat, память JVM.
## 3. Проектные представления

### 001-context
**Title:** Контекст системы
BudgetTrack — «чёрный ящик»:
- **Пользователь** — регистрация, категории, записи, лимиты, аналитика (HTTPS).
- **PostgreSQL** — хранение данных (JDBC).
- **Web Push API** — канал уведомлений. *Реализация отложена.*
- **Оператор** — установка, бэкап.

### 002-composition
**Title:** Слои серверной части
1. **Web:** AuthController, CategoryController, TransactionController, LimitController, RecurringExpenseController.
2. **Service:** CategoryService, TransactionService, LimitService, CalculatorService, RecurringExpenseService.
3. **Repository:** Spring Data JPA интерфейсы.
4. **Domain:** JPA-сущности.
5. **Security:** SecurityConfig, UserDetailsService (JWT).
6. **Scheduler:** RecurringExpenseScheduler.
7. **Config:** CORS, Jackson.
Направление вызовов: Web → Service → Repository → БД.

### 003-logical
**Title:** Сущности предметной области
- **User** — имя, email, хэш пароля.
- **Category** — название, тип (доход/расход), цвет; принадлежит User.
- **Transaction** — сумма, тип, ссылка на Category, ссылка на Product (опционально), дата/время авто.
- **Product** — название, ссылка на Category.
- **BudgetLimit** — ссылка на Category, месячный лимит, порог 80%.
- **SavingsGoal** — *отложено.*
- **RecurringExpense** — сумма, Category, правило повторения, next_run_date, active.
- **Notification** — *отложено.*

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
Правила: 401 — неавторизован; 403 — чужой ресурс; 404 — нет; 400 — ошибка ввода.

### 006-interaction
**Title:** Добавление записи о расходе
1. POST /api/transactions с телом {categoryId, amount, productName, note}.
2. Контроллер валидирует. Ошибки — 400.
3. TransactionService.create: ищет/создаёт Product по названию (case-insensitive). *Автодополнение отложено — только ручной ввод.*
4. В одной транзакции: создаёт Transaction, обновляет прогресс лимита.
5. LimitService: при ≥80% — запись уведомления; при ≥100% — запись о превышении.
6. COMMIT → 201.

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
### 008-state
**Title:** Состояния
- **Пользователь:** неавторизован / авторизован.
- **Лимит:** норма (<80%) / предупреждение (≥80% и <100%) / превышен (≥100%).
- **Повторяющийся расход:** активен / неактивен.
- **Цель накопления:** *отложено.*

### 009-concurrency
**Title:** Параллельный доступ
- Пулы потоков, сервисы stateless.
- `@Transactional` на всех операциях изменения.
- Идемпотентность recurring: `next_run_date` обновляется в той же транзакции.
- Изоляция: все запросы фильтруются по `user_id`.

### 010-patterns
**Title:** Паттерны
Слоистая архитектура, REST, Repository (Spring Data JPA), Service Layer, DTO, Dependency Injection, Scheduled Tasks, Observer/Event для уведомлений.

### 011-dependency
**Title:** Зависимости пакетов
`web` → `service` → `repository`; все → `domain`. `domain` не зависит ни от чего. Проверка через ArchUnit.

### 012-deployment
**Title:** Развёртывание
Docker Compose: контейнер `app` (Spring Boot, Java 17) + `postgres:16`. Обратный прокси с HTTPS. `pg_dump` по расписанию. Переменные окружения в `.env`. Миграции Flyway при старте.

### 013-resources
**Title:** Ресурсы
- HikariCP: до 10 соединений.
- Tomcat: до 50 потоков.
- JVM: 512 МБ heap.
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
| REQ-PERF-001 | 013-resources, 007-algorithm | 002 |
| REQ-SEC-001 … 003 | 005-interface, 004-information | 004 |
| REQ-REL-001, 002 | 006-interaction, 009-concurrency | 002, 005 |
| REQ-AVAIL-001 | 012-deployment | 002 |
| REQ-OBS-001 | 013-resources | — |
| REQ-COMP-001, 002 | 005-interface, 004-information | 002 |
| REQ-INST, BUILD, PORT | 012-deployment | 001, 002 |
| REQ-MAINT, REUSE | 010-patterns, 011-dependency | 001 |

### Приложение Б. План итераций (после первого раунда)

| ID | Feature | Priority | Оценка, дн. | Итерация |
|----|---------|----------|-------------|----------|
| INF-00 | Project foundation | 10 | 3 | 1 |
| F-01 | Authentication | 10 | 3 | 1 |
| F-02 | CRUD категорий | 10 | 2 | 1 |
| F-13 | Изоляция данных и безопасность API | 10 | 2 | 1 |
| F-03 | Добавление записей | 10 | 2 | 2 |
| F-05 | Лимиты и предупреждения | 10 | 3 | 2 |
| F-04 | Детализация (ручной ввод) | 30 | 1.5 | 2 |
| F-06 | Главный экран с визуализацией | 20 | 3 | 3 |
| F-07 | Калькулятор с агрегацией | 20 | 3 | 3 |
| F-08 | История категории | 30 | 2 | 3 |
| F-09 | Повторяющиеся расходы | 30 | 3 | 3 |
| F-10 | Push-напоминания | 50 | 2 | Отложено |
| F-11 | Цели накопления | 50 | 2 | Отложено |
| F-12 | Учёт доходов по источникам | 40 | 1.5 | Отложено |
| | **Итого нетто MVP** | | **25** | |

Срок: 3 итерации (6 недель). Порядок: аутентификация и категории — фундамент; лимиты и визуализация — ключевая ценность; калькулятор — рискованная функция по производительности. Push-уведомления, цели накопления и учёт доходов по источникам перенесены на последующие этапы. Детализация транзакций упрощена: ручной ввод названия продукта без автодополнения.

### Приложение В. Глоссарий предметной области

| Термин | Описание |
|--------|----------|
| Запись (Transaction) | Факт дохода/расхода с суммой, категорией, датой |
| Продукт (Product) | Конкретный товар в рамках категории |
| Лимит (Budget Limit) | Максимальная сумма расходов по категории за месяц |
| Порог предупреждения | 80% лимита |
| Повторяющийся расход | Шаблон регулярной траты |
| Агрегация | Суммирование трат по уникальным продуктам за период |
| Цель накопления | *Отложено* |