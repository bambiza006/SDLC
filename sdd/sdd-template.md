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
3. ExportService запрашивает TransactionRepository по фильтрам.
4. Apache POI создаёт Workbook, заполняет строки данными.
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