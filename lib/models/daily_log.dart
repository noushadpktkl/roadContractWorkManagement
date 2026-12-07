class DailyLog {
  int? id;
  int workId;
  String date;        // yyyy-MM-dd
  int workersCount;

  DailyLog({this.id, required this.workId, required this.date, required this.workersCount});

  Map<String, dynamic> toMap() => {
    'id': id,
    'work_id': workId,
    'date': date,
    'workers_count': workersCount,
  };

  factory DailyLog.fromMap(Map<String, dynamic> m) => DailyLog(
    id: m['id'],
    workId: m['work_id'],
    date: m['date'],
    workersCount: m['workers_count'],
  );
}