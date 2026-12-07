# Описание дизайна программного обеспечения

Для веб-приложения BudgetTrack (Трекер Бюджета)

Версия 0.5

Подготовил(а) Баяк А. И.

БГУИР, ФКСиС, кафедра ЭВМ

06.12.2026

## История изменений

| Name | Date | Reason For Changes | Version |
|------|------|--------------------|---------|
| Баяк А. И. | 09.11.2026 | Создание первоначальной версии документа | 0.1 |
| Баяк А. И. | 15.11.2026 | Корректировка приоритетов и плана итераций после первого раунда согласования с заказчиком | 0.2 |
| Баяк А. И. | 15.11.2026 | Добавление дизайна функции экспорта в Excel (REQ-FUNC-012) и обновление плана итераций после второго раунда | 0.3 |
| Баяк А. И. | 06.12.2026 | ЛР6: добавлены UML-диаграммы классов (представление 003-logical), компонентов (002-composition) и развёртывания (012-deployment) | 0.4 |
| Баяк А. И. | 06.12.2026 | Замена функций: экспорт в Excel (REQ-FUNC-012) исключён, автодополнение названий продуктов (REQ-FUNC-004) включено в MVP; диаграммы классов объединены в одну, базовый класс BaseEntity убран | 0.5 |

---

## 1. Введение

### 1.1 Назначение документа

SDD описывает, **КАК** система BudgetTrack реализует требования SRS. Документ предназначен для разработчика, тестировщика, заказчика и преподавателя.

### 1.2 Область применения

**Проектируемая система:** BudgetTrack (Трекер Бюджета), версия MVP 0.4.

Веб-приложение для персонального учёта доходов и расходов, анализа трат до уровня конкретных продуктов, контроля месячных лимитов. Серверная часть на Java (Spring Boot) предоставляет REST API, клиент работает в браузере. Данные хранятся в PostgreSQL.

**Не входит в MVP 0.4:** интеграция с банковскими API, мультивалютность, семейный бюджет, нативные мобильные приложения, AI-рекомендации, экспорт истории транзакций в Excel (REQ-FUNC-012, от функции отказались). Push-уведомления (REQ-FUNC-008), цели накопления (REQ-FUNC-009) и учёт доходов по источникам (REQ-FUNC-010) перенесены на последующие этапы по результатам первого раунда согласования.

**Добавлено во втором раунде:** автодополнение названий продуктов (REQ-FUNC-004) — реализуется junior-разработчиком в Спринте 4 (на месте исключённого экспорта).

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
| UML | Unified Modeling Language |
| PWA | Progressive Web App |
| MVP | Minimum Viable Product |

### 1.4 Ссылки

| Название | Версия | Расположение |
|----------|--------|--------------|
| Спецификация требований BudgetTrack | 0.4 | srs/srs-template.md |
| Шаблон SDD | — | sdd/sdd-template.md |
| Шаблон ADR | — | adr/adr-template.md |
| ADR 0001: REST API на Spring Boot (раздел «Моделирование статической структуры (UML)») | — | adr/0001-rest-api-spring-boot.md |
| ADR 0006: Автодополнение названий продуктов | — | adr/0006-product-autocomplete.md |
| UML-диаграммы ЛР6 (классы, компоненты, развёртывание) | — | docs/uml/ |

---

## 2. Обзор дизайна

### 2.1 Задачи стейкхолдеров

| Стейкхолдер | Основные задачи | Представления |
|-------------|-----------------|---------------|
| Заказчик | Простота учёта, контроль бюджета, аналитика, быстрый ввод названий продуктов | 001, 005, 007 |
| Разработчик | Простая структура, тестируемость | 002, 003, 010, 011 |
| Тестировщик | Предсказуемое поведение, трассируемость | 005, 006, приложение А |
| Оператор | Установка, настройка, бэкап | 012, 013 |
| Безопасность | Защита паролей, изоляция данных | 005, 009, 004 |

### 2.2 Точки зрения

- **2.2.1 Контекст** — границы системы: пользователь, PostgreSQL, Web Push API.
- **2.2.2 Композиция** — слои: контроллеры, сервисы, репозитории, домен, security, scheduler, config. *Визуализируется UML-диаграммой компонентов (рис. 2).*
- **2.2.3 Логическое** — классы: User, Category, Transaction, Product, BudgetLimit, SavingsGoal, RecurringExpense, Notification. *Визуализируется единой UML-диаграммой классов (рис. 1).*
- **2.2.4 Физическое** — один сервер приложений + PostgreSQL.
- **2.2.5 Структура** — пакеты web, service, repository, domain, security, config, scheduler.
- **2.2.6 Зависимости** — web → service → repository, обратные запрещены.
- **2.2.7 Информация** — таблицы БД.
- **2.2.8 Интерфейс** — REST API.
- **2.2.9 Взаимодействие** — сценарии.
- **2.2.10 Алгоритм** — агрегация, расчёт лимитов, поиск подсказок по префиксу.
- **2.2.11 Динамика состояний** — авторизация, статусы лимитов.
- **2.2.12 Параллелизм** — транзакции, идемпотентность.
- **2.2.13 Паттерны** — слоистая архитектура, Repository, DTO, DI.
- **2.2.14 Развёртывание** — Spring Boot + PostgreSQL, Docker Compose. *Визуализируется UML-диаграммой развёртывания (рис. 3).*
- **2.2.15 Ресурсы** — пул БД, потоки Tomcat, память JVM.

---

## 3. Проектные представления

### 001-context

**Title:** Контекст системы

BudgetTrack — «чёрный ящик»:
- **Пользователь** — регистрация, категории, записи (с подсказками названий продуктов), лимиты, аналитика (HTTPS).
- **PostgreSQL** — хранение данных (JDBC).
- **Web Push API** — канал уведомлений. *Реализация отложена.*
- **Оператор** — установка, бэкап.

### 002-composition

**Title:** Слои серверной части

1. **Web:** AuthController, CategoryController, TransactionController, ProductController, LimitController, CalculatorController, RecurringExpenseController.
2. **Service:** CategoryService, TransactionService, ProductService, LimitService, CalculatorService, RecurringExpenseService.
3. **Repository:** Spring Data JPA интерфейсы.
4. **Domain:** JPA-сущности.
5. **Security:** SecurityConfig, UserDetailsService (JWT).
6. **Scheduler:** RecurringExpenseScheduler.
7. **Config:** CORS, Jackson.

Направление вызовов: Web → Service → Repository → БД.

#### Диаграмма компонентов

![Рис. 2. Диаграмма компонентов BudgetTrack](./component.png)

*Рис. 2 — Диаграмма компонентов BudgetTrack (UML).*

**Компоненты:**

| Компонент | Пакет / технология | Назначение |
|-----------|--------------------|------------|
| Web Client (SPA) | React, браузер | UI: дашборд, история категории, форма записи с подсказками названий, калькулятор расходов |
| REST API | `web`, Spring MVC | Приём HTTP-запросов, валидация, формирование ответов (DTO) |
| Security | `security`, Spring Security, JWT, BCrypt | Аутентификация, проверка токена, изоляция данных по пользователю |
| Business Logic | `service` | Добавление записей, автодополнение названий продуктов, контроль лимитов, калькулятор, повторяющиеся расходы |
| Recurring Scheduler | `scheduler`, `@Scheduled` | Ежедневное (00:05) добавление повторяющихся расходов |
| Data Access | `repository`, `domain`, Spring Data JPA | Доступ к данным, JPA-сущности |
| PostgreSQL 16 | СУБД, Flyway | Хранение данных, миграции схемы |
| Notification Service | Web Push API | Уведомления о лимитах и напоминания. *Отложено* |

**Интерфейсы (assembly connectors):**

| Интерфейс | Предоставляет (provided) | Использует (required) |
|-----------|--------------------------|-----------------------|
| IRestApi | REST API | Web Client |
| IAuthentication | Security | REST API |
| IBudgetService | Business Logic | REST API |
| IDataAccess | Data Access | Business Logic, Security |
| IRecurringTasks | Business Logic | Recurring Scheduler |
| INotification | Notification Service *(отложено)* | Business Logic |
| IJdbc | PostgreSQL 16 | Data Access |

### 003-logical

**Title:** Сущности предметной области

- **User** — имя, email, хэш пароля.
- **Category** — название, тип (доход/расход), цвет; принадлежит User.
- **Transaction** — сумма, тип, ссылка на Category, ссылка на Product (опционально), дата/время авто, комментарий.
- **Product** — название, ссылка на Category; из названий продуктов пользователя формируются подсказки автодополнения.
- **BudgetLimit** — ссылка на Category, месячный лимит, порог 80%.
- **SavingsGoal** — *отложено.*
- **RecurringExpense** — сумма, Category, правило повторения, next_run_date, active.
- **Notification** — *отложено.*

#### Диаграмма классов

![Рис. 1. Диаграмма классов BudgetTrack](./class-diagram.png)

*Рис. 1 — Диаграмма классов BudgetTrack (UML): контроллеры, сервисы, репозитории, DTO и доменная модель.*

Диаграмма читается сверху вниз по слоям: контроллеры (пакет `web`, голубой), сервисы (`service`, жёлтый), репозитории (`repository`, зелёный), доменные классы (`domain`, белый). Слои приложения связаны с доменной моделью через репозитории (зависимости «manage»): сервисы работают с сущностями только через них. Для компактности показаны ключевые атрибуты и операции и ключевые сценарии (добавление записи, автодополнение, калькулятор); остальные контроллеры и сервисы (категории, повторяющиеся расходы) устроены аналогично, а планировщик показан на диаграмме компонентов (рис. 2). Атрибуты записаны в формате `видимость имя : тип [= значение]`, операции — `видимость имя(параметр : тип) : тип результата`; `-` — private, `+` — public. Классы `Notification` и `SavingsGoal` не показаны, так как их реализация отложена. Перечисления `TransactionType` (INCOME, EXPENSE) и `LimitStatus` (NORMAL, WARNING, EXCEEDED) использованы как типы атрибутов и результатов операций. Дата и время записи проставляются автоматически при создании (REQ-FUNC-003).

**Связи на диаграмме:**

| Связь | Тип | Кратность | Смысл |
|-------|-----|-----------|-------|
| Controller → Service | Ассоциация (направленная) | 1 | контроллер хранит ссылку на сервис и вызывает его операции |
| TransactionService → LimitService | Ассоциация | 1 | после сохранения записи пересчитывается прогресс лимита (представление 006) |
| Service → Repository | Ассоциация | 1 | доступ к данным только через интерфейсы репозиториев |
| ProductController → ProductService → ProductRepository | Ассоциации | 1 | автодополнение: поиск названий по префиксу (`findNamesByPrefix`) |
| TransactionRepository, ProductRepository, BudgetLimitRepository → JpaRepository<T, ID> | Обобщение (наследование интерфейсов) | — | репозитории наследуют типовые операции `save`, `findById` |
| TransactionController ⇢ TransactionRequest | Зависимость («use») | — | DTO используется как параметр операции контроллера |
| TransactionRepository ⇢ Transaction, ProductRepository ⇢ Product, BudgetLimitRepository ⇢ BudgetLimit | Зависимость («manage») | — | **связь слоёв приложения с доменной моделью**: репозиторий читает и сохраняет сущности соответствующего класса |
| User ◆— Transaction, Category, RecurringExpense | Композиция | 1 : 0..* | данные принадлежат пользователю и каскадно удаляются вместе с ним (REQ-FUNC-011, REQ-COMP-002) |
| Category ◆— BudgetLimit | Композиция | 1 : 0..1 | лимит задаётся на категорию и без неё не существует |
| Category ◇— Product | Агрегация | 1 : 0..* | продукты объединяются в категории, но существуют как самостоятельные объекты (для агрегации в калькуляторе и подсказок) |
| Transaction → Category | Ассоциация (направленная) | 0..* : 1 | каждая запись относится ровно к одной категории |
| Transaction → Product | Ассоциация (направленная) | 0..* : 0..1 | продукт в записи необязателен |
| RecurringExpense → Category | Ассоциация (направленная) | 0..* : 1 | шаблон расхода относится к категории |

Связь типа «реализация» на диаграмме не используется: реализации интерфейсов репозиториев генерирует Spring Data во время выполнения.

### 004-information

**Title:** Схема базы данных PostgreSQL

Таблицы: users, categories, transactions, products, budget_limits, recurring_expenses, savings_goals (*отложено*), notifications (*отложено*).

Индексы: transactions(user_id, created_at), transactions(category_id), products(user_id, name), products(user_id, lower(name) text_pattern_ops) для поиска подсказок по префиксу, recurring_expenses(user_id, active, next_run_date).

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
| GET | /api/products/suggest | **Автодополнение названий продуктов (параметр: query — введённое начало названия; ответ — до 10 названий)** |
| GET/POST/PUT/DELETE | /api/limits | Лимиты |
| GET | /api/limits/progress | Прогресс по лимитам |
| GET | /api/calculator | Агрегация по продуктам |
| GET/POST/PUT/DELETE | /api/recurring | Повторяющиеся расходы |

Правила: 401 — неавторизован; 403 — чужой ресурс; 404 — нет; 400 — ошибка ввода.

### 006-interaction

**Title:** Добавление записи о расходе

1. POST /api/transactions с телом {categoryId, amount, productName, note}.
2. Контроллер валидирует. Ошибки — 400.
3. TransactionService.create: ищет/создаёт Product по названию (case-insensitive). Название пользователь вводит с подсказками (см. сценарий ниже) или вручную.
4. В одной транзакции: создаёт Transaction, обновляет прогресс лимита.
5. LimitService: при ≥80% — запись уведомления; при ≥100% — запись о превышении.
6. COMMIT → 201.

**Title:** Автодополнение названия продукта

1. Пользователь вводит название в форме записи; после паузы в наборе (около 300 мс) SPA отправляет GET /api/products/suggest?query=<введённые символы>.
2. ProductController валидирует параметр (не пустой, длина ограничена) и вызывает ProductService.suggest(userId, prefix).
3. ProductService вызывает ProductRepository.findNamesByPrefix: поиск по началу названия без учёта регистра, только среди продуктов этого пользователя (изоляция по `user_id`, REQ-FUNC-011), не более 10 результатов.
4. Контроллер возвращает 200 со списком названий; SPA показывает их под полем ввода.
5. Пользователь выбирает подсказку (название подставляется в поле) или продолжает вводить новое название; новое название сохраняется при добавлении записи (сценарий выше) и далее попадает в подсказки.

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
```

**Title:** Поиск подсказок названий продуктов

```sql
SELECT p.name
FROM products p
WHERE p.user_id = :userId
  AND lower(p.name) LIKE lower(:prefix) || '%'
ORDER BY p.name
LIMIT 10;
```

Спецсимволы `%` и `_` во введённом префиксе экранируются перед подстановкой. Индекс `products(user_id, lower(name) text_pattern_ops)` позволяет выполнять поиск по префиксу без полного просмотра таблицы.

### 008-state

**Title:** Состояния

- **Пользователь:** неавторизован / авторизован.
- **Лимит:** норма (<80%) / предупреждение (≥80% и <100%) / превышен (≥100%).
- **Повторяющийся расход:** активен / неактивен.
- **Цель накопления:** *отложено.*

### 009-concurrency

**Title:** Параллельный доступ

- Пулы потоков, сервисы stateless.
- `@Transactional` на всех операциях изменения; `@Transactional(readOnly = true)` на операциях чтения, включая поиск подсказок.
- Идемпотентность recurring: `next_run_date` обновляется в той же транзакции.
- Изоляция: все запросы (включая поиск подсказок) фильтруются по `user_id`.

### 010-patterns

**Title:** Паттерны

Слоистая архитектура, REST, Repository (Spring Data JPA), Service Layer, DTO, Dependency Injection, Scheduled Tasks, Observer/Event для уведомлений.

### 011-dependency

**Title:** Зависимости пакетов

`web` → `service` → `repository`; `scheduler` → `service`; все → `domain`. `domain` не зависит ни от чего. Проверка через ArchUnit.

Эти зависимости отражены на диаграмме компонентов (рис. 2) через интерфейсы IBudgetService и IDataAccess и на диаграмме классов (рис. 1) через ассоциации между классами слоёв.

### 012-deployment

**Title:** Развёртывание

Docker Compose: контейнер `app` (Spring Boot, Java 17) + `postgres:16`. Обратный прокси с HTTPS. `pg_dump` по расписанию. Переменные окружения в `.env`. Миграции Flyway при старте.

#### Диаграмма развёртывания

![Рис. 3. Диаграмма развёртывания BudgetTrack](./deployment.png)

*Рис. 3 — Диаграмма развёртывания BudgetTrack (UML).*

**Узлы и среды выполнения:**

| Узел / среда | Стереотип | Содержимое |
|--------------|-----------|------------|
| Client Device | «device» | ПК или смартфон с шириной экрана от 360 px |
| Web Browser | «execution environment» | выполняет клиентское приложение (компонент Web Client) |
| Application Server | «node» | хост с Docker (Linux или Windows, REQ-PORT-001) и Docker Compose |
| Docker: nginx | «execution environment» | обратный прокси, терминирует HTTPS (REQ-SEC-002), раздаёт статику SPA |
| Docker: app | «execution environment» | JVM Java 17, Spring Boot, порт 8080 |
| Docker: postgres:16 | «execution environment» | СУБД PostgreSQL, том `pgdata` |

**Артефакты:**

| Артефакт | Где размещается | Что реализует / содержит |
|----------|-----------------|--------------------------|
| spa-bundle (index.html, main.js) | Web Browser | manifest → компонент Web Client (SPA) |
| nginx.conf, spa-dist/ | Docker: nginx | конфигурация прокси (HTTPS), собранная статика SPA |
| budgettrack-backend.jar | Docker: app | manifest → REST API, Business Logic, Data Access, Security, Recurring Scheduler; внутри: классы `com.budgettrack.*`, библиотеки (spring-boot, jjwt, postgresql), миграции Flyway `db/migration` |
| budgettrack_db, pgdata | Docker: postgres:16 | схема БД, история Flyway, файлы БД на томе |
| backup_*.sql.gz | Application Server | резервные копии, создаваемые `pg_dump` по расписанию |

**Каналы связи (communication paths):** браузер ↔ nginx — HTTPS :443; nginx ↔ app — HTTP :8080 (REST/JSON); app ↔ postgres — JDBC :5432. Контейнеры описываются файлом `docker-compose.yml`, секреты задаются в `.env`; канал к Web Push Service не показан, так как уведомления отложены.

### 013-resources

**Title:** Ресурсы

- HikariCP: до 10 соединений.
- Tomcat: до 50 потоков.
- JVM: 512 МБ heap (достаточно для агрегации калькулятора на 10 000 записей).
- Планировщик: recurring — раз в сутки в 00:05.
- Автодополнение: запросы короткие (до 10 строк), индекс по префиксу; на клиенте запросы отправляются после паузы в наборе, чтобы не перегружать сервер.

---

## 4. Решения

### 001-rest-api-spring-boot

**Title:** REST API на Spring Boot

Выбран вариант **«Spring Boot REST + SPA»**, потому что он даёт гибкость адаптивного UI, возможность в будущем добавить PWA с push-уведомлениями и легко масштабируется до мобильного приложения.

**More Information:** Полный документ: `adr/0001-rest-api-spring-boot.md` (в т. ч. раздел «Моделирование статической структуры (UML)» с пояснением диаграмм классов, компонентов и развёртывания). Реализует требования REQ-INT-001 … REQ-INT-004, REQ-INT-010.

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

### 006-product-autocomplete

**Title:** Автодополнение названий продуктов на стороне сервера

Выбран вариант **«Серверный поиск по префиксу (REST-эндпоинт `/api/products/suggest`)»**, потому что подсказки берутся из актуальных данных пользователя, не требуют загрузки всех названий в браузер и легко изолируются в отдельный контроллер и сервис для параллельной разработки junior-разработчиком.

**More Information:** Полный документ: `adr/0006-product-autocomplete.md`. Реализует требование REQ-FUNC-004. *Заменяет прежнее решение об экспорте в Excel (Apache POI), от которого отказались.*

---

## 5. Приложения

### Приложение А. Трассируемость требований SRS к представлениям

| Требования SRS | Представления | Решения |
|----------------|---------------|---------|
| REQ-INT-001 … 004 | 005-interface, 002-composition | 001 |
| REQ-INT-010, 011 | 005-interface, 004-information | 001, 002 |
| REQ-FUNC-001 | 005-interface, 008-state | 004 |
| REQ-FUNC-002, 003 | 002-composition, 005-interface, 003-logical | 001 |
| REQ-FUNC-004 (автодополнение) | 003-logical, 005-interface, 006-interaction, 007-algorithm, 004-information | 006 |
| REQ-FUNC-005 | 008-state, 006-interaction, 005-interface | 003 |
| REQ-FUNC-006 | 007-algorithm, 004-information | 002 |
| REQ-FUNC-007 | 013-resources, 009-concurrency, 008-state | 005 |
| REQ-FUNC-008 | 013-resources, 009-concurrency, 008-state | 003, 005 — *отложено* |
| REQ-FUNC-009 | 003-logical, 005-interface | 001 — *отложено* |
| REQ-FUNC-010 | 003-logical, 005-interface | 001 — *отложено* |
| REQ-FUNC-011 | 009-concurrency, 005-interface | 004 |
| REQ-FUNC-012 | — | — *исключено из MVP* |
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
| REQ-FUNC-004 | Детализация транзакций (ввод названия продукта) | 30 | 0.5 | Спринт 3 (2 нед.) | Основной разработчик |
| REQ-FUNC-004 | Автодополнение названий продуктов | 10 | 1.5 | Спринт 4 (2 нед.) | Junior-разработчик |
| REQ-FUNC-012 | Экспорт истории транзакций в Excel (XLSX) | — | — | Исключено из MVP | — |
| REQ-FUNC-008 | Push-уведомления о лимитах | 50 | 1.0 | Отложено | — |
| REQ-FUNC-009 | Цели накопления с прогресс-баром | 50 | 1.0 | Отложено | — |
| REQ-FUNC-010 | Учёт доходов по источникам | 40 | 0.5 | Отложено | — |

**Срок и бюджет:** Общий срок разработки сохранён без сдвига дедлайна за счёт параллелизации задач и привлечения junior-разработчика на 2 недели в Спринте 4 (+600 BYN). Итоговый бюджет проекта составляет **7 000 BYN**. Автодополнение названий продуктов занимает в плане место исключённого экспорта в Excel. Push-уведомления, цели накопления и учёт доходов по источникам перенесены на последующие этапы.

### Приложение В. Глоссарий предметной области

| Термин | Описание |
|--------|----------|
| Запись (Transaction) | Факт дохода/расхода с суммой, категорией, датой и комментарием |
| Продукт (Product) | Конкретный товар в рамках категории |
| Лимит (Budget Limit) | Максимальная сумма расходов по категории за месяц |
| Порог предупреждения | 80% лимита |
| Повторяющийся расход | Шаблон регулярной траты |
| Агрегация | Суммирование трат по уникальным продуктам за период |
| Автодополнение | Подсказка названий продуктов из ранее введённых пользователем названий по мере набора |
| Цель накопления | *Отложено* |

### Приложение Г. Перечень UML-диаграмм статической структуры (ЛР6)

| Рис. | Диаграмма | Представление SDD | Файл | Связанные требования |
|------|-----------|-------------------|------|----------------------|
| 1 | Диаграмма классов | 003-logical, 011-dependency | docs/uml/class-diagram.png | REQ-FUNC-002 … 007, 011, REQ-MAINT-001 |
| 2 | Диаграмма компонентов | 002-composition | docs/uml/component.png | REQ-INT-001, 010, 011, REQ-SEC-003 |
| 3 | Диаграмма развёртывания | 012-deployment | docs/uml/deployment.png | REQ-SEC-002, REQ-PORT-001, REQ-AVAIL-001, REQ-BUILD-001 |
