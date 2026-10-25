package BudgetTracker {

    part def Application {
        attribute title = "Бюджет Студента";

        part navBar : BottomNavBar;
        part mainScreen : MainDashboard;
        part categoriesScreen : CategoriesScreen;
        part calculatorScreen : ExpenseCalculator;
        part incomesScreen : IncomesScreen;
        part savingsScreen : SavingsScreen;
    }

    part def BottomNavBar {
        attribute tabs = "Главная, Категории, Калькулятор, Доходы, Накопления";
    }

    part def MainDashboard {
        attribute charts = "Графики расходов/доходов";
        attribute limitBars = "Вертикальные шкалы лимитов";
    }

    part def CategoriesScreen {
        attribute categoryList = "Список категорий в столбик";
    }

    part def ExpenseCalculator {
        attribute startDate = "Начать подсчет с";
        attribute endDate = "Закончить подсчет";
        attribute results = "Агрегированные продукты за период";
    }

    part def IncomesScreen {
        attribute sources = "Работа, Стипендия, Родители";
    }

    part def SavingsScreen {
        attribute goals = "Цели накопления";
    }
}