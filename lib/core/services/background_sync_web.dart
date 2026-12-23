/// Web build: no WorkManager, no background isolates.
const backgroundTaskName = 'dayflow-daily-refresh';

Future<void> refreshRemindersFromStorage() async {}

void backgroundDispatcher() {}

Future<void> registerBackgroundRefresh() async {}

Future<void> refreshRemindersNow() async {}
