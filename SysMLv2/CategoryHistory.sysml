package BudgetTracker {

    part def CategoryHistoryPage {
        attribute title = "История категории";

        part header : Header;
        part recordList : RecordList;
        part addRecordBtn : AddRecordButton;
    }

    part def Header {
        attribute title = "Название категории";
        attribute backButton = "Назад к категориям";
        attribute totalSum = "Итого за период";
    }

    part def RecordList {
        attribute records = "Продукт, Сумма, Дата, Время";
        attribute sorting = "Новые записи снизу";
    }

    part def AddRecordButton {
        attribute productField = "Название продукта";
        attribute amountField = "Сумма";
        attribute timeField = "Автоматически";
    }
}